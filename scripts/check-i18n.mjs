#!/usr/bin/env node
// Two checks on a client's translations (i18next JSON, one file per language),
// run by CI for the app:
//   1. every language carries the same keys, so none falls back silently
//      (STANDARDS §6: ru and kk in every product, en here too);
//   2. every literal key the code asks for exists. Keys built at run time
//      (t(`accounts.types.${type}`)) are checked by their prefix.
//
//   node scripts/check-i18n.mjs <locales dir> <source dir>...
import fs from "node:fs"
import path from "node:path"

const [dir, ...sources] = process.argv.slice(2)
if (!dir || sources.length === 0) {
  console.error("usage: check-i18n.mjs <locales dir> <source dir>...")
  process.exit(64)
}

const resources = Object.fromEntries(
  fs.readdirSync(dir).filter((f) => f.endsWith(".json")).sort()
    .map((f) => [path.basename(f, ".json"), JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"))]),
)
const flatten = (obj, prefix = "") =>
  Object.entries(obj).flatMap(([k, v]) =>
    v && typeof v === "object" && !Array.isArray(v) ? flatten(v, `${prefix}${k}.`) : [`${prefix}${k}`],
  )

const langs = Object.keys(resources)
const keys = Object.fromEntries(langs.map((l) => [l, new Set(flatten(resources[l]))]))
const all = new Set(langs.flatMap((l) => [...keys[l]]))
// i18next plural forms differ by language (ru has _few and _many, kk and en do not).
const base = (k) => k.replace(/_(zero|one|two|few|many|other)$/, "")
const has = (l, k) => keys[l].has(k) || [...keys[l]].some((x) => base(x) === k)

const problems = []
for (const k of all) {
  const missing = langs.filter((l) => !has(l, base(k)))
  if (missing.length) problems.push(`${k}: missing in ${missing.join(", ")}`)
}

const files = []
const walk = (d) => {
  for (const e of fs.readdirSync(d, { withFileTypes: true })) {
    const p = path.join(d, e.name)
    if (e.isDirectory()) {
      if (e.name !== "node_modules" && !e.name.startsWith(".")) walk(p)
    } else if (/\.tsx?$/.test(e.name) && !e.name.endsWith(".d.ts")) files.push(p)
  }
}
sources.forEach(walk)

const known = (k) => langs.every((l) => has(l, k) || [...keys[l]].some((x) => x.startsWith(`${k}.`)))
for (const f of files) {
  const text = fs.readFileSync(f, "utf8")
  for (const m of text.matchAll(/\bt\(\s*["'`]([a-z][\w]*(?:\.[\w]+)+)["'`]/g)) {
    if (!known(m[1])) problems.push(`${f}: t("${m[1]}") has no translation`)
  }
  for (const m of text.matchAll(/\bt\(\s*`([a-z][\w]*(?:\.[\w]+)*)[._]\$\{/g)) {
    const prefix = m[1]
    if (!langs.every((l) => [...keys[l]].some((x) => x.startsWith(prefix)))) {
      problems.push(`${f}: t(\`${prefix}…\`) matches no key`)
    }
  }
}

if (problems.length) {
  console.error([...new Set(problems)].sort().join("\n"))
  console.error(`\n${problems.length} translation problem(s) in ${dir}`)
  process.exit(1)
}
console.log(`${dir}: ${all.size} keys in ${langs.join(", ")}, ${files.length} files checked`)
