"use client";
import { useState } from "react";
import type { Locale, Messages } from "@/lib/i18n";

const ENDPOINT = process.env.NEXT_PUBLIC_WAITLIST_ENDPOINT ?? "";
const CONTACT = process.env.NEXT_PUBLIC_CONTACT_EMAIL ?? "";

export function Waitlist({ m, locale }: { m: Messages; locale: Locale }) {
  const [state, setState] = useState<"idle" | "sending" | "ok" | "error" | "invalid">("idle");

  // No endpoint configured → no pretend form. Show an honest notice instead.
  if (!ENDPOINT) {
    return (
      <p className="text-center opacity-80">
        {m.waitlist.closed}{" "}
        {CONTACT ? <a className="font-semibold text-primary underline" href={`mailto:${CONTACT}`}>{CONTACT}</a> : null}
      </p>
    );
  }

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    const email = String(f.get("email") ?? "").trim();
    const consent = f.get("consent") === "on";
    if (!/^[^@\s]+@[^@\s]+\.[^@\s]{2,}$/.test(email) || !consent) return setState("invalid");
    setState("sending");
    try {
      const res = await fetch(ENDPOINT, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, consent, locale, source: "website", company: String(f.get("company") ?? "") }),
      });
      setState(res.ok ? "ok" : "error");
    } catch {
      setState("error");
    }
  }

  if (state === "ok") return <p role="status" className="text-center text-lg font-semibold text-accent">{m.waitlist.success}</p>;

  return (
    <form onSubmit={submit} className="mx-auto max-w-md space-y-3" noValidate>
      <div className="flex flex-col gap-2 sm:flex-row">
        <label htmlFor="email" className="sr-only">Email</label>
        <input id="email" name="email" type="email" required autoComplete="email" placeholder={m.waitlist.placeholder} dir="ltr"
          className="flex-1 rounded-full border border-black/10 bg-white px-5 py-3 text-ink outline-none focus:ring-2 focus:ring-primary" />
        <button disabled={state === "sending"} className="rounded-full bg-primary px-6 py-3 font-semibold text-white hover:bg-primary/90 disabled:opacity-60">
          {m.waitlist.submit}
        </button>
      </div>
      {/* Honeypot, hidden from people and assistive tech. */}
      <input name="company" tabIndex={-1} autoComplete="off" aria-hidden="true" className="hidden" />
      <label className="flex items-start gap-2 text-sm opacity-80">
        <input type="checkbox" name="consent" className="mt-1" /> <span>{m.waitlist.consent}</span>
      </label>
      {state === "error" && <p role="alert" className="text-sm text-red-500">{m.waitlist.error}</p>}
      {state === "invalid" && <p role="alert" className="text-sm text-red-500">{m.waitlist.invalid}</p>}
    </form>
  );
}
