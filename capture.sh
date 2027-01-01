#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
: "${CAPTURE_URL:?Set CAPTURE_URL to the exact preview URL}"
: "${CAPTURE_DIR:?Set CAPTURE_DIR outside the project for capture evidence}"
/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
/usr/bin/time -p node --input-type=module - <<'NODE'
import { mkdirSync } from 'node:fs'
import { createRequire } from 'node:module'
import { dirname, join } from 'node:path'
import { pathToFileURL } from 'node:url'

const url = process.env.CAPTURE_URL
const output = process.env.CAPTURE_DIR
if (!url || !output) throw Object.assign(new Error('CAPTURE_URL and CAPTURE_DIR are required.'), { exitCode: 1 })
try {
  const parsed = new URL(url)
  if (!['http:', 'https:'].includes(parsed.protocol)) throw new Error('CAPTURE_URL must use HTTP or HTTPS.')
} catch (error) { throw Object.assign(error, { exitCode: 1 }) }
mkdirSync(output, { recursive: true })
const runtime = join(process.env.HOME, '.local/share/omgithub-playwright')
const require = createRequire(join(runtime, 'package.json'))
let chromium
try { ({ chromium } = require('playwright')) }
catch (error) { console.error('Browser automation runtime unavailable:', error.message); process.exit(75) }
const timed = async (label, fn) => {
  const start = Date.now()
  try { return await fn() }
  finally { console.log(`${label}: ${(Date.now() - start) / 1000}s`) }
}
const transient = error => Object.assign(error, { exitCode: 75 })
let browser
try {
  browser = await timed('browser launch', () => chromium.launch({
    headless: true,
    timeout: 30000,
    args: ['--no-sandbox', '--disable-dev-shm-usage', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--enable-unsafe-webgpu']
  }).catch(transient))
  for (const [name, width, height] of [['desktop', 1440, 900], ['mobile', 390, 844]]) {
    const page = await timed(`${name} page creation`, () => browser.newPage({ viewport: { width, height }, deviceScaleFactor: 1 }).catch(transient))
    const defects = []
    page.on('pageerror', error => defects.push(error.message))
    page.on('response', response => {
      if (response.status() >= 400 && new URL(response.url()).origin === new URL(url).origin) defects.push(`HTTP ${response.status()} ${response.url()}`)
    })
    const response = await timed(`${name} navigation`, () => page.goto(url, { waitUntil: 'load', timeout: 120000 }).catch(transient))
    if (!response?.ok()) {
      const status = response?.status()
      throw Object.assign(new Error(`Preview returned HTTP ${status ?? 'no response'} for ${url}`), {
        exitCode: !status || [408, 429, 500, 502, 503, 504].includes(status) ? 75 : 1
      })
    }
    await timed(`${name} rendered-content wait`, async () => {
      await page.locator('body').waitFor({ state: 'visible', timeout: 120000 })
      await page.waitForFunction(() => {
        const canvas = [...document.querySelectorAll('canvas')].find(node => {
          const rect = node.getBoundingClientRect()
          return rect.width > 0 && rect.height > 0 && node.width > 0 && node.height > 0
        })
        return Boolean(canvas)
      }, { timeout: 120000 })
      await page.waitForTimeout(1200)
    }).catch(error => {
      if (error.name === 'TimeoutError') throw Object.assign(new Error(`Rendered game canvas did not become ready (${name}): ${error.message}`), { exitCode: 1 })
      throw error
    })
    if (defects.length) throw Object.assign(new Error(`Page/rendering errors (${name}): ${defects.join('; ')}`), { exitCode: 1 })
    await timed(`${name} screenshot`, () => page.screenshot({ path: join(output, `final-${name}.png`), fullPage: true, timeout: 30000 }).catch(error => {
      if (!browser.isConnected() || error.name === 'TimeoutError') throw transient(error)
      throw error
    }))
    await timed(`${name} page close`, () => page.close())
  }
} catch (error) {
  console.error(error)
  process.exitCode = error.exitCode || 1
} finally {
  if (browser) await timed('browser close', () => browser.close()).catch(error => {
    console.error(error)
    process.exitCode ||= 75
  })
}
NODE
