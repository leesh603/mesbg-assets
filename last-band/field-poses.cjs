// The first eight drawings of every fighter share band.png's registration.
// An independently drawn ninth is stored in a separate low-use page so
// regular movement never has to hold two pages for every combatant.
const slots = Object.freeze(['new','step','attack','hurt','brace','ready','follow','pass'])
const special = new Set(['watcher_in_the_water','witchking_fellbeast'])
const width = 160, height = 120, baseline = 114
const stripWidth = slots.length * width
const details = require('./game/details.json')
const detailPath = id => Object.hasOwn(details,id) ? 'details/'+id : id
const density = id => (Object.hasOwn(details,id) || id === "glorfindel_foot" || id === "glorfindel_mounted") ? 2 : 1
module.exports = {density, detailPath, slots, special, width, height, baseline, stripWidth}
