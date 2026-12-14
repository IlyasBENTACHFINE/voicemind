import Link from "next/link";
import { Logo } from "./Logo";
import { locales, type Locale, type Messages } from "@/lib/i18n";

const LANG_LABEL: Record<Locale, string> = { en: "EN", fr: "FR", ar: "ع" };

export function Header({ locale, m }: { locale: Locale; m: Messages }) {
  return (
    <header className="sticky top-0 z-20 border-b border-black/5 bg-white/75 backdrop-blur dark:border-white/10 dark:bg-[#101114]/75">
      <nav className="mx-auto flex max-w-6xl items-center gap-6 px-5 py-3" aria-label="Main">
        <Link href={`/${locale}`} className="flex items-center gap-2 font-bold tracking-tight">
          <Logo size={30} /> <span>VoiceMind</span>
        </Link>
        <div className="hidden flex-1 gap-5 text-sm opacity-80 md:flex">
          <a href="#how">{m.nav.how}</a>
          <a href="#features">{m.nav.features}</a>
          <a href="#pricing">{m.nav.pricing}</a>
          <a href="#faq">{m.nav.faq}</a>
        </div>
        <div className="ms-auto flex items-center gap-1 text-sm" aria-label="Language">
          {locales.map((l) => (
            <Link key={l} href={`/${l}`} hrefLang={l} aria-current={l === locale ? "page" : undefined}
              className={`rounded-md px-2 py-1 ${l === locale ? "bg-primary/10 font-semibold text-primary" : "opacity-70 hover:opacity-100"}`}>
              {LANG_LABEL[l]}
            </Link>
          ))}
        </div>
        <a href="#waitlist" className="hidden rounded-full bg-primary px-4 py-2 text-sm font-semibold text-white shadow-sm hover:bg-primary/90 sm:inline-block">
          {m.nav.waitlist}
        </a>
      </nav>
    </header>
  );
}
