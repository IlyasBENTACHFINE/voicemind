import Link from "next/link";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { Header } from "@/components/Header";
import { Footer } from "@/components/Footer";
import { getMessages, isLocale, locales } from "@/lib/i18n";
import { LEGAL_DOCS, readLegal, type LegalSlug } from "@/lib/legal";
import { renderMarkdown } from "@/lib/markdown.mjs";

export const dynamicParams = false;

export function generateStaticParams() {
  return locales.flatMap((locale) => Object.keys(LEGAL_DOCS).map((doc) => ({ locale, doc })));
}

export async function generateMetadata({ params }: { params: Promise<{ doc: string }> }): Promise<Metadata> {
  const { doc } = await params;
  const d = LEGAL_DOCS[doc as LegalSlug];
  return d ? { title: `${d.title} — VoiceMind`, robots: { index: false } } : {};
}

export default async function LegalPage({ params }: { params: Promise<{ locale: string; doc: string }> }) {
  const { locale, doc } = await params;
  if (!isLocale(locale) || !(doc in LEGAL_DOCS)) notFound();
  const m = getMessages(locale);
  const html = renderMarkdown(readLegal(doc as LegalSlug));
  return (
    <>
      <Header locale={locale} m={m} />
      <main className="mx-auto max-w-3xl px-5 py-12">
        {locale !== "en" && <p className="mb-6 rounded-xl bg-primary/10 p-3 text-sm">{m.legal.englishOnly}</p>}
        <article dir="ltr" lang="en" className="prose-legal" dangerouslySetInnerHTML={{ __html: html }} />
        <Link href={`/${locale}`} className="mt-10 inline-block text-primary underline">{m.legal.back}</Link>
      </main>
      <Footer locale={locale} m={m} />
    </>
  );
}
