import { lazy, Suspense } from 'react';
import { content } from './content/ar';

import { Navbar } from './components/Navbar';
import { Hero } from './components/Hero';
import { SubjectShelf } from './components/SubjectShelf';
import { ProblemSolution } from './components/ProblemSolution';
import { ExamsShowcase } from './components/ExamsShowcase';
import { PracticeDemo } from './components/PracticeDemo';
import { AiMarkingDemo } from './components/AiMarkingDemo';
import { FeatureGrid } from './components/FeatureGrid';
import { ActivityTeaser } from './components/ActivityTeaser';
import { HowItWorks } from './components/HowItWorks';
import { FreeVsCredits } from './components/FreeVsCredits';
import { Pricing } from './components/Pricing';
import { Trust } from './components/Trust';
import { Faq } from './components/Faq';
import { FinalCta } from './components/FinalCta';
import { Footer } from './components/Footer';

const ActivitiesPortal = lazy(() => import('./activities/ActivitiesPortal'));

export default function App() {
  if (/^\/activities(?:\/|$)/.test(window.location.pathname)) {
    return <Suspense fallback={<p className="container" role="status">جارٍ تحميل الأنشطة…</p>}><ActivitiesPortal /></Suspense>;
  }
  return (
    <>
      <a className="skip-link" href="#main">
        {content.nav.skip}
      </a>
      <Navbar />
      <main id="main">
        <Hero />
        <SubjectShelf />
        <ProblemSolution />
        <ExamsShowcase />
        <PracticeDemo />
        <AiMarkingDemo />
        <FeatureGrid />
        <ActivityTeaser />
        <HowItWorks />
        <FreeVsCredits />
        <Pricing />
        <Trust />
        <Faq />
        <FinalCta />
      </main>
      <Footer />
    </>
  );
}
