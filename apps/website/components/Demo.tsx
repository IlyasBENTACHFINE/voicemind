"use client";
import { useState } from "react";
import type { Messages } from "@/lib/i18n";

type Item = { type: "event" | "task" | "reminder" | "idea" | "shopping" | "note"; title: string; when?: string; extra?: string };
type Example = { label: string; text: string; dirRtl?: boolean; items: Item[] };

// Hand-written illustrations of the review screen. Not generated live and
// labelled as illustrative on the page.
const EXAMPLES: Example[] = [
  {
    label: "English",
    text: "Tomorrow I have a meeting with Sarah at 10 AM. Remind me to call my dentist on Friday. I also need to buy milk and eggs.",
    items: [
      { type: "event", title: "Meeting with Sarah", when: "Tomorrow · 10:00" },
      { type: "reminder", title: "Call my dentist", when: "Friday · 09:00" },
      { type: "shopping", title: "Shopping list", extra: "Milk · Eggs" },
    ],
  },
  {
    label: "Darija + Français",
    text: "Demain 3andi réunion m3a Ahmed à 10 heures, et vendredi khasni nkhalles la facture.",
    items: [
      { type: "event", title: "Réunion avec Ahmed", when: "Demain · 10:00" },
      { type: "task", title: "Payer la facture", when: "Vendredi", extra: "finance" },
    ],
  },
  {
    label: "العربية",
    dirRtl: true,
    text: "ذكرني أن أتصل بأمي الليلة، وعندي فكرة لتطبيق جديد للطبخ.",
    items: [
      { type: "reminder", title: "الاتصال بأمي", when: "اليوم · 19:00" },
      { type: "idea", title: "تطبيق جديد للطبخ" },
    ],
  },
  {
    label: "Español",
    text: "Mañana tengo una cita con el médico a las 9 y tengo que comprar leche.",
    items: [
      { type: "event", title: "Cita con el médico", when: "Mañana · 09:00" },
      { type: "shopping", title: "Lista de compras", extra: "Leche" },
    ],
  },
];

const STYLE: Record<Item["type"], { color: string; icon: string }> = {
  event: { color: "#635BFF", icon: "📅" },
  task: { color: "#22C7A9", icon: "✓" },
  reminder: { color: "#F59E0B", icon: "⏰" },
  idea: { color: "#8B5CF6", icon: "💡" },
  shopping: { color: "#EC4899", icon: "🛒" },
  note: { color: "#64748B", icon: "📝" },
};

export function Demo({ m }: { m: Messages }) {
  const [i, setI] = useState(0);
  const ex = EXAMPLES[i];
  return (
    <div className="rounded-3xl border border-black/5 bg-white p-5 shadow-xl shadow-primary/5 dark:border-white/10 dark:bg-white/5 sm:p-8">
      <div role="tablist" aria-label="Examples" className="mb-6 flex flex-wrap gap-2">
        {EXAMPLES.map((e, idx) => (
          <button key={e.label} role="tab" aria-selected={idx === i} onClick={() => setI(idx)}
            className={`rounded-full px-4 py-1.5 text-sm transition ${idx === i ? "bg-primary text-white" : "bg-black/5 hover:bg-black/10 dark:bg-white/10"}`}>
            {e.label}
          </button>
        ))}
      </div>
      <div className="grid gap-6 md:grid-cols-2">
        <div>
          <p className="mb-2 text-xs font-semibold uppercase tracking-wide opacity-60">{m.demo.you}</p>
          <blockquote dir={ex.dirRtl ? "rtl" : "ltr"} className="rounded-2xl bg-paper p-4 text-lg leading-relaxed dark:bg-black/30">
            {ex.text}
          </blockquote>
        </div>
        <div>
          <p className="mb-2 text-xs font-semibold uppercase tracking-wide opacity-60">{m.demo.review}</p>
          <ul className="space-y-3" dir={ex.dirRtl ? "rtl" : "ltr"}>
            {ex.items.map((it) => (
              <li key={it.title} className="flex items-start gap-3 rounded-2xl border border-black/5 p-3 dark:border-white/10">
                <span className="grid h-9 w-9 shrink-0 place-items-center rounded-xl text-white" style={{ background: STYLE[it.type].color }} aria-hidden>
                  {STYLE[it.type].icon}
                </span>
                <span className="min-w-0">
                  <span className="block font-semibold">{it.title}</span>
                  {(it.when || it.extra) && (
                    <span className="block text-sm opacity-70">{[it.when, it.extra].filter(Boolean).join(" · ")}</span>
                  )}
                </span>
                <span className="ms-auto text-primary" aria-hidden>☑</span>
              </li>
            ))}
          </ul>
        </div>
      </div>
      <p className="mt-5 text-xs opacity-60">{m.demo.label}</p>
    </div>
  );
}
