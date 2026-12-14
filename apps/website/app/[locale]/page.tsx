import { notFound } from "next/navigation";
import { Header } from "@/components/Header";
import { Footer } from "@/components/Footer";
import { Demo } from "@/components/Demo";
import { Waitlist } from "@/components/Waitlist";
import { PhonePreview } from "@/components/PhonePreview";
import { getMessages, isLocale, siteUrl } from "@/lib/i18n";

const APP_STORE = process.env.NEXT_PUBLIC_APP_STORE_URL ?? "";
const PLAY_STORE = process.env.NEXT_PUBLIC_PLAY_STORE_URL ?? "";

export default async function Home({ params }: { params: Promise<{ locale: string }> }) {
  const { locale } = await params;
  if (!isLocale(locale)) notFound();
  const m = getMessages(locale);
  const jsonLd = {
    "@context": "https://schema.org",
    "@type": "SoftwareApplication",
    name: "VoiceMind",
    applicationCategory: "ProductivityApplication",
    operatingSystem: "iOS, Android",
    description: m.meta.description,
    url: `${siteUrl}/${locale}`,
  };
  const features = [m.features.f1, m.features.f2, m.features.f3, m.features.f4, m.features.f5, m.features.f6, m.features.f7, m.features.f8];

  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }} />
      <Header locale={locale} m={m} />
      <main>
        <section className="relative overflow-hidden">
          <div className="pointer-events-none absolute inset-0 -z-10 bg-[radial-gradient(60%_50%_at_50%_0%,rgba(99,91,255,0.18),transparent)]" />
          <div className="mx-auto grid max-w-6xl items-center gap-12 px-5 py-20 md:grid-cols-[1.2fr_1fr] md:py-28">
            <div>
              <span className="inline-block rounded-full bg-accent/15 px-3 py-1 text-sm font-medium text-accent">{m.hero.badge}</span>
              <h1 className="mt-5 text-5xl font-extrabold leading-[1.05] tracking-tight sm:text-6xl">
                {m.hero.title}
                <br />
                <span className="bg-gradient-to-r from-primary to-secondary bg-clip-text text-transparent">{m.hero.titleAccent}</span>
              </h1>
              <p className="mt-6 max-w-xl text-lg opacity-80">{m.hero.subtitle}</p>
              <div className="mt-8 flex flex-wrap gap-3">
                <a href="#waitlist" className="rounded-full bg-primary px-6 py-3 font-semibold text-white shadow-lg shadow-primary/30 hover:bg-primary/90">{m.hero.cta}</a>
                <a href="#demo" className="rounded-full border border-black/10 px-6 py-3 font-semibold hover:bg-black/5 dark:border-white/20">{m.hero.secondary}</a>
              </div>
              {/* Store badges appear only once real store URLs exist. */}
              {(APP_STORE || PLAY_STORE) && (
                <div className="mt-6 flex gap-3 text-sm">
                  {APP_STORE && <a className="underline" href={APP_STORE}>App Store</a>}
                  {PLAY_STORE && <a className="underline" href={PLAY_STORE}>Google Play</a>}
                </div>
              )}
            </div>
            <PhonePreview caption="Design preview" />
          </div>
        </section>

        <section id="demo" className="mx-auto max-w-6xl scroll-mt-20 px-5 py-16">
          <h2 className="text-3xl font-bold tracking-tight">{m.demo.title}</h2>
          <p className="mb-8 mt-2 opacity-70">{m.demo.subtitle}</p>
          <Demo m={m} />
        </section>

        <section id="how" className="mx-auto max-w-6xl scroll-mt-20 px-5 py-16">
          <h2 className="text-3xl font-bold tracking-tight">{m.how.title}</h2>
          <ol className="mt-8 grid gap-5 md:grid-cols-3">
            {[[m.how.s1, m.how.s1d], [m.how.s2, m.how.s2d], [m.how.s3, m.how.s3d]].map(([t, d], i) => (
              <li key={t} className="rounded-3xl border border-black/5 bg-white p-6 dark:border-white/10 dark:bg-white/5">
                <span className="grid h-10 w-10 place-items-center rounded-full bg-primary/10 font-bold text-primary">{i + 1}</span>
                <h3 className="mt-4 text-lg font-semibold">{t}</h3>
                <p className="mt-2 opacity-75">{d}</p>
              </li>
            ))}
          </ol>
        </section>

        <section id="features" className="mx-auto max-w-6xl scroll-mt-20 px-5 py-16">
          <h2 className="text-3xl font-bold tracking-tight">{m.features.title}</h2>
          <ul className="mt-8 grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
            {features.map((f) => (
              <li key={f} className="rounded-2xl border border-black/5 bg-white p-5 dark:border-white/10 dark:bg-white/5">
                <span className="mb-3 block h-1.5 w-8 rounded-full bg-gradient-to-r from-primary to-accent" />
                {f}
              </li>
            ))}
          </ul>
        </section>

        <section className="mx-auto grid max-w-6xl gap-6 px-5 py-16 md:grid-cols-2">
          <div className="rounded-3xl bg-gradient-to-br from-primary to-secondary p-8 text-white">
            <h2 className="text-2xl font-bold">{m.languages.title}</h2>
            <p className="mt-3 opacity-90">{m.languages.body}</p>
            <p className="mt-5 rounded-2xl bg-white/15 p-4 italic" dir="ltr">{m.languages.example}</p>
          </div>
          <div className="rounded-3xl border border-black/5 bg-white p-8 dark:border-white/10 dark:bg-white/5">
            <h2 className="text-2xl font-bold">{m.privacy.title}</h2>
            <ul className="mt-4 space-y-3">
              {[m.privacy.p1, m.privacy.p2, m.privacy.p3, m.privacy.p4].map((p) => (
                <li key={p} className="flex gap-3"><span className="text-accent" aria-hidden>●</span><span className="opacity-85">{p}</span></li>
              ))}
            </ul>
          </div>
        </section>

        <section id="pricing" className="mx-auto max-w-6xl scroll-mt-20 px-5 py-16">
          <h2 className="text-3xl font-bold tracking-tight">{m.pricing.title}</h2>
          <div className="mt-8 grid gap-5 md:grid-cols-2">
            <div className="rounded-3xl border border-black/5 bg-white p-7 dark:border-white/10 dark:bg-white/5">
              <h3 className="text-xl font-semibold">{m.pricing.free}</h3>
              <p className="mt-1 text-3xl font-extrabold">{m.pricing.freePrice}</p>
              <ul className="mt-5 space-y-2">{m.pricing.freeItems.map((x) => <li key={x}>✓ {x}</li>)}</ul>
            </div>
            <div className="rounded-3xl border-2 border-primary bg-white p-7 shadow-xl shadow-primary/10 dark:bg-white/5">
              <h3 className="text-xl font-semibold text-primary">{m.pricing.pro}</h3>
              <p className="mt-1 text-2xl font-extrabold">{m.pricing.proPrice}</p>
              <p className="text-sm opacity-70">{m.pricing.proTrial}</p>
              <ul className="mt-5 space-y-2">{m.pricing.proItems.map((x) => <li key={x}>✓ {x}</li>)}</ul>
            </div>
          </div>
          <p className="mt-4 text-sm opacity-60">{m.pricing.note}</p>
        </section>

        <section id="faq" className="mx-auto max-w-3xl scroll-mt-20 px-5 py-16">
          <h2 className="text-3xl font-bold tracking-tight">{m.faq.title}</h2>
          <div className="mt-6 divide-y divide-black/10 dark:divide-white/10">
            {m.faq.items.map((f) => (
              <details key={f.q} className="group py-4">
                <summary className="cursor-pointer list-none font-semibold">{f.q}</summary>
                <p className="mt-2 opacity-80">{f.a}</p>
              </details>
            ))}
          </div>
        </section>

        <section id="waitlist" className="scroll-mt-20 px-5 py-20">
          <div className="mx-auto max-w-3xl rounded-3xl bg-white p-10 text-center shadow-xl shadow-primary/10 dark:bg-white/5">
            <h2 className="text-3xl font-bold tracking-tight">{m.waitlist.title}</h2>
            <p className="mb-6 mt-2 opacity-70">{m.waitlist.subtitle}</p>
            <Waitlist m={m} locale={locale} />
          </div>
        </section>
      </main>
      <Footer locale={locale} m={m} />
    </>
  );
}
