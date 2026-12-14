// Content guardrails: locale parity, honesty rules, markdown safety.
import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync, readdirSync } from "node:fs";
import { renderMarkdown } from "../lib/markdown.mjs";

const load = (l) => JSON.parse(readFileSync(new URL(`../messages/${l}.json`, import.meta.url)));
const shape = (o) => (Array.isArray(o) ? [`[${o.length}]`, ...(o[0] ? shape(o[0]) : [])] : typeof o === "object" ? Object.keys(o).sort().flatMap((k) => [k, ...shape(o[k]).map((s) => `${k}.${s}`)]) : []);

test("all locales have identical message keys", () => {
  const en = shape(load("en"));
  for (const l of ["fr", "ar"]) assert.deepEqual(shape(load(l)), en, `${l} differs from en`);
});

test("no fabricated social proof or fake store links", () => {
  const files = [
    ...["en", "fr", "ar"].map((l) => `messages/${l}.json`),
    ...readdirSync(new URL("../components", import.meta.url)).map((f) => `components/${f}`),
    "app/[locale]/page.tsx",
  ];
  const banned = [/testimonial/i, /\d[\d,.]*\s*(k\+|\+)?\s*(downloads|users|reviews)/i, /★/, /\brating/i, /apps\.apple\.com/i, /play\.google\.com/i, /trusted by/i];
  for (const f of files) {
    const s = readFileSync(new URL(`../${f}`, import.meta.url), "utf8");
    for (const b of banned) assert.ok(!b.test(s), `${f} matches ${b}`);
  }
});

test("Darija is never claimed as fully supported", () => {
  for (const l of ["en", "fr", "ar"]) {
    const s = JSON.stringify(load(l).languages) + JSON.stringify(load(l).faq);
    assert.match(s, /beta|bêta|تجريبي/);
  }
});

test("markdown renderer escapes HTML and neutralizes unsafe links", () => {
  const html = renderMarkdown("# T\n\n<script>alert(1)</script> [x](javascript:alert(1)) **b**\n\n| a | b |\n|---|---|\n| 1 | 2 |");
  assert.ok(!html.includes("<script>"));
  assert.ok(html.includes('href="#"'));
  assert.ok(html.includes("<strong>b</strong>"));
  assert.ok(html.includes("<td>1</td>"));
});

test("legal drafts are marked as drafts", () => {
  const dir = new URL("../../../docs/legal/", import.meta.url);
  for (const f of readdirSync(dir)) assert.match(readFileSync(new URL(f, dir), "utf8"), /DRAFT/, f);
});
