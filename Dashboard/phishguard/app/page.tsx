import Link from 'next/link'
import {
  AlertTriangle,
  ArrowRight,
  Brain,
  ChartNoAxesCombined,
  CheckCircle2,
  FileText,
  Link2,
  Mail,
  QrCode,
  Radar,
  ShieldCheck,
  Sparkles,
  Timer,
} from 'lucide-react'

const scanners = [
  {
    title: 'Link Intelligence',
    text: 'Realtime URL reputation, lexical analysis, and risk scoring in one scan.',
    href: '/link',
    icon: Link2,
  },
  {
    title: 'Email Forensics',
    text: 'Analyze suspicious messages and detect social engineering patterns quickly.',
    href: '/email',
    icon: Mail,
  },
  {
    title: 'Document Inspection',
    text: 'Review uploaded docs for hidden malicious indicators and scam signals.',
    href: '/doc',
    icon: FileText,
  },
  {
    title: 'QR Safety Scanner',
    text: 'Decode QR content and classify destination risk before opening links.',
    href: '/qr-scan',
    icon: QrCode,
  },
]

const highlights = [
  { label: 'Threat Detection Accuracy', value: '99.9%' },
  { label: 'Malicious Attempts Flagged', value: '231+' },
  { label: 'Protection Availability', value: '24/7' },
  { label: 'Realtime Scan Pipeline', value: '<2s' },
]

const timeline = [
  {
    title: 'Capture',
    text: 'Collect URLs, message text, document payloads, and QR data safely.',
    icon: Radar,
  },
  {
    title: 'Classify',
    text: 'Run model inference and apply layered heuristic checks.',
    icon: Brain,
  },
  {
    title: 'Respond',
    text: 'Show clear confidence scores and defensive next actions.',
    icon: ShieldCheck,
  },
]

export default function HomePage() {
  return (
    <div className="relative overflow-hidden rounded-[2rem] border border-white/10 bg-[radial-gradient(circle_at_top_right,rgba(20,184,166,0.18),transparent_40%),radial-gradient(circle_at_10%_20%,rgba(251,191,36,0.12),transparent_35%),linear-gradient(180deg,#08111f_0%,#0d1424_42%,#101826_100%)] text-white shadow-[0_30px_80px_rgba(0,0,0,0.45)]">
      <div className="hero-grid-bg absolute inset-0 pointer-events-none" />
      <div className="float-orb absolute -top-24 left-8 h-64 w-64 rounded-full bg-teal-300/20 blur-3xl" />
      <div className="float-orb-delayed absolute -right-24 top-40 h-72 w-72 rounded-full bg-amber-300/20 blur-3xl" />

      <section className="relative px-6 pb-16 pt-14 sm:px-10 sm:pt-18 lg:px-14">
        <div className="reveal-up flex flex-wrap items-center gap-3">
          <span className="inline-flex items-center gap-2 rounded-full border border-teal-300/35 bg-teal-300/12 px-4 py-1.5 text-xs font-semibold tracking-[0.14em] text-teal-100">
            <Sparkles className="h-3.5 w-3.5" />
            AI CYBER DEFENSE SUITE
          </span>
          <span className="inline-flex items-center gap-2 rounded-full border border-amber-300/35 bg-amber-300/12 px-4 py-1.5 text-xs font-semibold tracking-[0.14em] text-amber-100">
            <Timer className="h-3.5 w-3.5" />
            LIVE PROTECTION
          </span>
        </div>

        <div className="mt-7 grid gap-8 lg:grid-cols-[1.1fr_0.9fr] lg:items-end">
          <div className="reveal-up stagger-1">
            <h1 className="max-w-3xl text-4xl font-black leading-[1.03] text-white sm:text-5xl lg:text-6xl">
              Spot scams faster.
              <span className="block bg-gradient-to-r from-teal-200 via-cyan-100 to-amber-200 bg-clip-text text-transparent">
                Decide with confidence.
              </span>
            </h1>
            <p className="mt-5 max-w-2xl text-base leading-relaxed text-slate-200/85 sm:text-lg">
              PhishGuard combines model-driven detection with practical safety workflows so students and teams can analyze phishing links, emails, documents, and QR codes from one sharp dashboard.
            </p>

            <div className="mt-8 flex flex-wrap gap-3">
              <Link
                href="/install"
                className="inline-flex items-center gap-2 rounded-xl bg-gradient-to-r from-teal-400 to-cyan-400 px-5 py-3 text-sm font-bold text-slate-950 transition-transform duration-300 hover:scale-[1.03]"
              >
                Install Extension
                <ArrowRight className="h-4 w-4" />
              </Link>
              <Link
                href="/report"
                className="inline-flex items-center gap-2 rounded-xl border border-white/20 bg-white/5 px-5 py-3 text-sm font-semibold text-white transition-all duration-300 hover:border-amber-200/50 hover:bg-white/10"
              >
                Report Incident
                <AlertTriangle className="h-4 w-4" />
              </Link>
            </div>
          </div>

          <div className="reveal-up stagger-2 grid gap-3 sm:grid-cols-2">
            {highlights.map((item) => (
              <div
                key={item.label}
                className="rounded-2xl border border-white/15 bg-white/6 p-4 backdrop-blur-md transition-all duration-300 hover:-translate-y-0.5 hover:border-teal-200/40"
              >
                <p className="text-2xl font-black text-teal-100">{item.value}</p>
                <p className="mt-1 text-xs font-medium uppercase tracking-[0.12em] text-slate-300/90">
                  {item.label}
                </p>
              </div>
            ))}
          </div>
        </div>
      </section>

      <section className="relative border-y border-white/10 bg-black/20 px-6 py-12 sm:px-10 lg:px-14">
        <div className="reveal-up flex items-center justify-between gap-3">
          <h2 className="text-2xl font-extrabold text-white sm:text-3xl">Core Scanners</h2>
          <span className="hidden items-center gap-2 rounded-full border border-white/15 bg-white/5 px-3 py-1 text-xs font-semibold tracking-[0.12em] text-slate-300 sm:inline-flex">
            <ChartNoAxesCombined className="h-3.5 w-3.5" />
            MODEL + RULE ENGINE
          </span>
        </div>

        <div className="mt-6 grid gap-4 md:grid-cols-2 xl:grid-cols-4">
          {scanners.map((card, idx) => (
            <Link
              key={card.title}
              href={card.href}
              className={`reveal-up rounded-2xl border border-white/12 bg-gradient-to-b from-white/10 to-white/5 p-5 transition-all duration-300 hover:-translate-y-1 hover:border-cyan-200/50 hover:shadow-[0_16px_38px_rgba(20,184,166,0.2)] stagger-${(idx % 3) + 1}`}
            >
              <card.icon className="h-5 w-5 text-cyan-200" />
              <h3 className="mt-3 text-lg font-bold text-white">{card.title}</h3>
              <p className="mt-2 text-sm leading-relaxed text-slate-300/90">{card.text}</p>
              <div className="mt-4 inline-flex items-center gap-1.5 text-xs font-bold uppercase tracking-[0.12em] text-teal-200">
                Open Scanner
                <ArrowRight className="h-3.5 w-3.5" />
              </div>
            </Link>
          ))}
        </div>
      </section>

      <section className="relative px-6 py-14 sm:px-10 lg:px-14">
        <div className="reveal-up max-w-3xl">
          <h2 className="text-2xl font-extrabold text-white sm:text-3xl">How The Protection Loop Works</h2>
          <p className="mt-3 text-sm leading-relaxed text-slate-300/90 sm:text-base">
            A compact workflow keeps security understandable: gather evidence, classify risk, and guide action.
          </p>
        </div>

        <div className="mt-7 grid gap-4 md:grid-cols-3">
          {timeline.map((step, idx) => (
            <div
              key={step.title}
              className={`reveal-up rounded-2xl border border-white/12 bg-white/6 p-5 backdrop-blur-sm stagger-${idx + 1}`}
            >
              <step.icon className="h-5 w-5 text-amber-200" />
              <h3 className="mt-3 text-lg font-bold text-white">{step.title}</h3>
              <p className="mt-2 text-sm text-slate-300/90">{step.text}</p>
              <div className="mt-4 inline-flex items-center gap-2 text-xs font-semibold text-emerald-200">
                <CheckCircle2 className="h-4 w-4" />
                Verified Stage
              </div>
            </div>
          ))}
        </div>

        <div className="reveal-up stagger-3 mt-10 flex flex-wrap items-center justify-between gap-4 rounded-2xl border border-amber-200/20 bg-gradient-to-r from-amber-200/12 via-white/10 to-teal-200/12 p-5">
          <div>
            <p className="text-xs font-bold uppercase tracking-[0.16em] text-amber-100/90">Ready to harden your browsing?</p>
            <p className="mt-2 text-base font-semibold text-white sm:text-lg">Use scanners, train awareness, and block risky domains before they spread.</p>
          </div>
          <Link
            href="/dashboard"
            className="inline-flex items-center gap-2 rounded-xl bg-white px-4 py-2.5 text-sm font-bold text-slate-900 transition-transform duration-300 hover:scale-[1.03]"
          >
            Go To Dashboard
            <ArrowRight className="h-4 w-4" />
          </Link>
        </div>
      </section>
    </div>
  )
}
