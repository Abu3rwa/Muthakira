import { useEffect } from 'react';
import { Navigate, Outlet, RouterProvider, createBrowserRouter } from 'react-router-dom';
import { useApp } from '../core/l10n.js';
import { ActivityDetailScreen, ActivityListScreen, ActivityPlayScreen } from '../features/activities/ActivityScreens.jsx';
import { ForgotPasswordScreen, LoginScreen, RecoveryCodeScreen, SignupScreen, WelcomeScreen } from '../features/auth/AuthScreens.jsx';
import { restoreSession, useSession } from '../features/auth/session.js';
import { PackagesScreen, PaymentDetailScreen, PaymentsScreen } from '../features/payments/PaymentScreens.jsx';
import { SubmitReceiptScreen } from '../features/payments/SubmitReceiptScreen.jsx';
import { LedgerScreen, WalletScreen } from '../features/wallet/WalletScreens.jsx';
import { AnswerKeysScreen, ExamDetailScreen, ExamListScreen, PaperScreen } from '../features/exams/ExamScreens.jsx';
import { HomeScreen } from '../features/home/HomeScreen.jsx';
import { AboutScreen, DiagnosticsScreen, ProfileScreen, SettingsScreen, SupportScreen } from '../features/profile/AccountScreens.jsx';
import { BlockedScreen, MaintenanceScreen, NotFoundScreen, PrivacyScreen, SplashScreen, TermsScreen } from '../features/system/SystemScreens.jsx';
import { Card, Icon, Page, SnackHost } from '../ui/index.jsx';
import { AppShell, OpenFrame, RequireStudent, VisitorsOnly, useScrollMemory } from './AppShell.jsx';

function Root() {
  const { status } = useSession();
  useScrollMemory();
  useEffect(() => { if (status === 'unknown') void restoreSession(); }, [status]);
  return <>{status === 'unknown' ? <SplashScreen /> : <Outlet />}<SnackHost /></>;
}

const Start = () => <Navigate to={useSession().status === 'signedIn' ? '/home' : '/welcome'} replace />;
const Blocked = () => (useSession().status === 'blocked' ? <BlockedScreen /> : <Navigate to="/" replace />);

/** Holds the place of a tab whose phase is not built yet. */
function ComingPhase({ title }) {
  const { t } = useApp();
  return (
    <Page title={t(title)}>
      <Card className="row" style={{ gap: 'var(--space-sm)' }}><span className="muted"><Icon name="hourglass_empty_rounded" /></span><div className="grow"><p className="t-title-small">{t('comingSoon')}</p><p className="t-body-small muted">{t('comingSoonHint')}</p></div></Card>
    </Page>
  );
}

export const routes = [{
  element: <Root />,
  children: [
    { path: '/', element: <Start /> },
    {
      element: <VisitorsOnly />,
      children: [
        { path: '/welcome', element: <WelcomeScreen /> },
        { path: '/login', element: <LoginScreen /> },
        { path: '/signup', element: <SignupScreen /> },
        { path: '/forgot', element: <ForgotPasswordScreen /> },
      ],
    },
    { path: '/recovery', element: <RecoveryCodeScreen /> },
    { path: '/terms', element: <TermsScreen /> },
    { path: '/privacy', element: <PrivacyScreen /> },
    { path: '/blocked', element: <Blocked /> },
    { path: '/maintenance', element: <MaintenanceScreen /> },
    {
      element: <OpenFrame />,
      children: [
        { path: '/activities', element: <ActivityListScreen /> },
        { path: '/activities/:id', element: <ActivityDetailScreen /> },
        { path: '/settings', element: <SettingsScreen /> },
        { path: '/support', element: <SupportScreen /> },
        { path: '/about', element: <AboutScreen /> },
        { path: '/diagnostics', element: <DiagnosticsScreen /> },
      ],
    },
    { path: '/activities/:id/play', element: <ActivityPlayScreen /> },
    {
      element: <RequireStudent />,
      children: [{
        element: <AppShell />,
        children: [
          { path: '/home', element: <HomeScreen /> },
          { path: '/exams', element: <ExamListScreen /> },
          { path: '/exams/:id', element: <ExamDetailScreen /> },
          { path: '/exams/:id/paper', element: <PaperScreen /> },
          { path: '/exams/:id/keys', element: <AnswerKeysScreen /> },
          { path: '/practice/*', element: <ComingPhase title="practiceTitle" /> },
          { path: '/wallet', element: <WalletScreen /> },
          { path: '/profile', element: <ProfileScreen /> },
        ],
      }, {
        // These cover the tabs on a phone, as in the phone app.
        element: <AppShell pushed />,
        children: [
          { path: '/wallet/ledger', element: <LedgerScreen /> },
          { path: '/packages', element: <PackagesScreen /> },
          { path: '/payments', element: <PaymentsScreen /> },
          { path: '/payments/:id', element: <PaymentDetailScreen /> },
          { path: '/payments/:id/submit', element: <SubmitReceiptScreen /> },
        ],
      }],
    },
    { path: '*', element: <NotFoundScreen /> },
  ],
}];

export const createRouter = () => createBrowserRouter(routes);
export const App = ({ router }) => <RouterProvider router={router} />;
