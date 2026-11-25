/** 局部放大截图：定位某个选择器，截该元素（用于排查细节） */
import puppeteer from 'puppeteer-core'
import path from 'path'
import fs from 'fs'

const BASE = 'http://127.0.0.1:5172'
const API = 'http://127.0.0.1:5172/api'
const OUT = path.resolve(process.cwd(), '../runtime/smoke')
fs.mkdirSync(OUT, { recursive: true })

const targets = JSON.parse(process.argv[2])

const r = await fetch(API + '/auth/login', {
  method: 'POST',
  headers: { 'Content-Type': 'application/json' },
  body: JSON.stringify({ username: process.argv[3] || 'owner01', password: process.argv[4] || '123456' })
})
const j = await r.json()
const d = j.data

const browser = await puppeteer.launch({
  executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  headless: 'new', args: ['--no-sandbox', '--disable-gpu'],
  defaultViewport: { width: 1440, height: 900 }
})
const page = await browser.newPage()
await page.goto(BASE + '/login', { waitUntil: 'domcontentloaded' })
await page.evaluate(v => {
  localStorage.setItem('token', v.token)
  localStorage.setItem('user', JSON.stringify(v.userInfo))
  localStorage.setItem('permissions', JSON.stringify(v.permissions || []))
  localStorage.setItem('menus', JSON.stringify(v.menus || []))
}, d)

for (const [url, sel, name] of targets) {
  await page.goto(BASE + url, { waitUntil: 'networkidle2' })
  await new Promise(res => setTimeout(res, 900))
  const el = await page.$(sel)
  if (!el) { console.log('miss', url, sel); continue }
  await el.screenshot({ path: path.join(OUT, name + '.png') })
  console.log('shot', name)
}
await browser.close()
