import Link from "next/link";
import type { Locale, Messages } from "@/lib/i18n";
import { Logo } from "./Logo";

export function Footer({ locale, m }: { locale: Locale; m: Messages }) {
  const contact = process.env.NEXT_PUBLIC_CONTACT_EMAIL;
  return (
    <footer className="border-t border-black/5 py-10 text-sm dark:border-white/10">
      <div className="mx-auto flex max-w-6xl flex-col gap-6 px-5 md:flex-row md:items-start md:justify-between">
        <div className="flex items-center gap-2 font-semibold"><Logo size={24} /> VoiceMind</div>
        <nav className="flex flex-wrap gap-x-5 gap-y-2 opacity-80" aria-label="Legal">
          <Link href={`/${locale}/privacy`}>{m.footer.privacy}</Link>
          <Link href={`/${locale}/terms`}>{m.footer.terms}</Link>
          <Link href={`/${locale}/ai-disclosure`}>{m.footer.ai}</Link>
          <Link href={`/${locale}/delete-account`}>{m.footer.deletion}</Link>
          {contact ? <a href={`mailto:${contact}`}>{m.footer.contact}</a> : null}
        </nav>
      </div>
      <p className="mx-auto mt-6 max-w-6xl px-5 text-xs opacity-60">
        © {new Date().getFullYear()} VoiceMind. {m.footer.brand} {m.footer.draft}
      </p>
    </footer>
  );
}
