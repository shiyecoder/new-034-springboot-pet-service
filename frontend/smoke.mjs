/**
 * build 阶段自检：逐角色登录、逐页面截图，检查控制台报错与破图。
 * 用法：复制到 frontend/ 目录后 `node smoke.mjs`（依赖 frontend 内的 puppeteer-core）
 */
import puppeteer from 'puppeteer-core'
import fs from 'fs'
import path from 'path'

const BASE = 'http://127.0.0.1:5172'
const API = 'http://127.0.0.1:5172/api'
const OUT = path.resolve(process.cwd(), '../runtime/smoke')
fs.mkdirSync(OUT, { recursive: true })

const CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'

const ROLES = [
  {
    user: 'admin', pass: 'admin123', name: 'admin',
    pages: [
      ['/dashboard', 'admin-dashboard'], ['/orders', 'admin-orders'], ['/pets', 'admin-pets'],
      ['/cremations', 'admin-cremations'], ['/storages', 'admin-storages'],
      ['/memorials', 'admin-memorials'], ['/goods', 'admin-goods'],
      ['/goods-orders', 'admin-goods-orders'], ['/services', 'admin-services'],
      ['/reminds', 'admin-reminds'], ['/notices', 'admin-notices'], ['/users', 'admin-users'],
      ['/roles', 'admin-roles'], ['/menus', 'admin-menus'], ['/logs', 'admin-logs'],
      ['/profile', 'admin-profile']
    ]
  },
  {
    user: 'staff01', pass: '123456', name: 'staff',
    pages: [['/dispatch', 'staff-dispatch'], ['/my-orders', 'staff-my-orders'], ['/pets', 'staff-pets']]
  },
  {
    user: 'cremator01', pass: '123456', name: 'cremator',
    pages: [['/cremation-today', 'cremator-today'], ['/cremation-records', 'cremator-records']]
  },
  {
    user: 'owner01', pass: '123456', name: 'owner',
    pages: [
      ['/portal/home', 'owner-home'], ['/portal/booking', 'owner-booking'],
      ['/portal/pets', 'owner-pets'], ['/portal/orders', 'owner-orders'],
      ['/portal/orders/33', 'owner-order-detail'], ['/portal/memorial', 'owner-memorial-list'],
      ['/portal/memorial/5', 'owner-memorial-detail'], ['/portal/goods', 'owner-goods'],
      ['/portal/notices', 'owner-notices'], ['/portal/profile', 'owner-profile']
    ]
  }
]

const problems = []

async function login(user, pass) {
  const r = await fetch(API + '/auth/login', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ username: user, password: pass })
  })
  const j = await r.json()
  if (j.code !== 200) throw new Error('login failed: ' + user + ' ' + JSON.stringify(j))
  return j.data
}

const browser = await puppeteer.launch({
  executablePath: CHROME, headless: 'new',
  args: ['--no-sandbox', '--disable-gpu'], defaultViewport: { width: 1440, height: 900 }
})

// 登录页单独截一张
const loginPage = await browser.newPage()
await loginPage.goto(BASE + '/login', { waitUntil: 'networkidle2' })
await new Promise(r => setTimeout(r, 600))
await loginPage.screenshot({ path: path.join(OUT, 'login.png'), fullPage: true })
await loginPage.close()

for (const role of ROLES) {
  const data = await login(role.user, role.pass)
  const page = await browser.newPage()
  const errs = []
  page.on('console', m => { if (m.type() === 'error') errs.push(m.text()) })
  page.on('pageerror', e => errs.push('pageerror: ' + e.message))

  await page.goto(BASE + '/login', { waitUntil: 'domcontentloaded' })
  await page.evaluate(d => {
    localStorage.setItem('token', d.token)
    localStorage.setItem('user', JSON.stringify(d.userInfo))
    localStorage.setItem('permissions', JSON.stringify(d.permissions || []))
    localStorage.setItem('menus', JSON.stringify(d.menus || []))
  }, data)

  for (const [url, name] of role.pages) {
    errs.length = 0
    await page.goto(BASE + url, { waitUntil: 'networkidle2' })
    await new Promise(r => setTimeout(r, 900))
    const info = await page.evaluate(() => {
      const bad = [...document.images]
        .filter(i => i.getAttribute('src') && i.complete && i.naturalWidth === 0)
        .map(i => i.getAttribute('src'))
      const body = document.body.innerText.trim()
      return { bad, len: body.length, text: body.slice(0, 60) }
    })
    await page.screenshot({ path: path.join(OUT, name + '.png'), fullPage: true })
    const line = `${role.name.padEnd(9)} ${url.padEnd(24)} text=${String(info.len).padStart(4)} 破图=${info.bad.length} 报错=${errs.length}`
    if (info.bad.length || errs.length || info.len < 40) {
      problems.push({ url, bad: info.bad, errs: [...errs], text: info.text })
      console.log('!! ' + line)
      if (info.bad.length) console.log('   破图: ' + info.bad.join(', '))
      if (errs.length) console.log('   报错: ' + errs.slice(0, 3).join(' | '))
    } else {
      console.log('ok ' + line)
    }
  }
  await page.close()
}

await browser.close()
fs.writeFileSync(path.join(OUT, 'problems.json'), JSON.stringify(problems, null, 2))
console.log('\n汇总：问题页 ' + problems.length + ' 个，截图目录 ' + OUT)
