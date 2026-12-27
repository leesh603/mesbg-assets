// Web build: every character sheet as its own lossless WebP beside the pack, fetched on demand by game/sheets.gd.
const fs = require('fs'), path = require('path'), sharp = require('sharp')
const src = path.join(__dirname, 'game/field'), out = path.join(process.argv[2], 'field')
;(async () => {
  fs.mkdirSync(out, { recursive: true })
  // The Ringbearer font may only travel with its whole original archive.
  fs.mkdirSync(path.join(process.argv[2], 'fonts'), { recursive: true })
  fs.copyFileSync(path.join(__dirname, 'fonts/ringbearer.zip'), path.join(process.argv[2], 'fonts/ringbearer.zip'))
  let total = 0, names = fs.readdirSync(src).filter(f => f.endsWith('.png'))
  for (const f of fs.readdirSync(out)) if (!names.includes(f.replace('.webp', '.png'))) fs.unlinkSync(path.join(out, f))
  for (const f of names) {
    const file = path.join(src, f), to = path.join(out, f.replace('.png', '.webp'))
    await sharp(file).webp({ lossless: true, effort: 6, exact: true }).toFile(to)
    const a = await sharp(file).ensureAlpha().raw().toBuffer(), b = await sharp(to).ensureAlpha().raw().toBuffer()
    for (let i = 0; i < a.length; i += 4) if (a[i + 3] !== b[i + 3] || (a[i + 3] && (a[i] !== b[i] || a[i + 1] !== b[i + 1] || a[i + 2] !== b[i + 2]))) throw Error(f + ' differs')
    total += fs.statSync(to).size
  }
  console.log(names.length + ' sheets', (total / 1048576).toFixed(1) + ' MiB')
})()
