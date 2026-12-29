import { useEffect } from 'react';
import { Navigate, Outlet, RouterProvider, createBrowserRouter } from 'react-router-dom';
import { ActivityDetailScreen, ActivityListScreen, ActivityPlayScreen } from '../features/activities/ActivityScreens.jsx';
import { ForgotPasswordScreen, LoginScreen, RecoveryCodeScreen, SignupScreen, WelcomeScreen } from '../features/auth/AuthScreens.jsx';
import { restoreSession, useSession } from '../features/auth/session.js';
import { PackagesScreen, PaymentDetailScreen, PaymentsScreen } from '../features/payments/PaymentScreens.jsx';
import { SubmitReceiptScreen } from '../features/payments/SubmitReceiptScreen.jsx';
import { LedgerScreen, WalletScreen } from '../features/wallet/WalletScreens.jsx';
import { AnswerKeysScreen, ExamDetailScreen, ExamListScreen, PaperScreen } from '../features/exams/ExamScreens.jsx';
import { HomeScreen } from '../features/home/HomeScreen.jsx';
import { AddMaterialScreen, GenerationConfirmScreen, GenerationScreen, MaterialsScreen } from '../features/materials/MaterialScreens.jsx';
import { AdaptiveSessionScreen } from '../features/practice/AdaptiveSession.jsx';
import { AdaptiveSetupScreen, PracticeHubScreen } from '../features/practice/HubScreens.jsx';
import { ResultScreen } from '../features/practice/ResultScreen.jsx';
import { SessionScreen } from '../features/practice/SessionScreen.jsx';
import { sendWaiting } from '../features/practice/practice.js';
import { AboutScreen, DiagnosticsScreen, ProfileScreen, SettingsScreen, SupportScreen } from '../features/profile/AccountScreens.jsx';
import { BlockedScreen, MaintenanceScreen, NotFoundScreen, PrivacyScreen, SplashScreen, TermsScreen } from '../features/system/SystemScreens.jsx';
import { SnackHost } from '../ui/index.jsx';
import { AppShell, OpenFrame, RequireStudent, VisitorsOnly, useScrollMemory } from './AppShell.jsx';

function Root() {
  const { status } = useSession();
  useScrollMemory();
  useEffect(() => { if (status === 'unknown') void restoreSession(); }, [status]);
  // Answers written without a connection go out as soon as there is one.
  useEffect(() => {
    if (status !== 'signedIn') return undefined;
    void sendWaiting();
    window.addEventListener('online', sendWaiting);
    return () => window.removeEventListener('online', sendWaiting);
  }, [status]);
  return <>{status === 'unknown' ? <SplashScreen /> : <Outlet />}<SnackHost /></>;
}

const Start = () => <Navigate to={useSession().status === 'signedIn' ? '/home' : '/welcome'} replace />;
const Blocked = () => (useSession().status === 'blocked' ? <BlockedScreen /> : <Navigate to="/" replace />);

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
          { path: '/practice', element: <PracticeHubScreen /> },
          { path: '/practice/session/:attemptId', element: <SessionScreen /> },
          { path: '/practice/session/:attemptId/result', element: <ResultScreen /> },
          { path: '/practice/adaptive', element: <AdaptiveSetupScreen /> },
          { path: '/practice/adaptive/:attemptId', element: <AdaptiveSessionScreen /> },
          { path: '/practice/materials', element: <MaterialsScreen /> },
          { path: '/practice/materials/add', element: <AddMaterialScreen /> },
          { path: '/practice/materials/generations/:id', element: <GenerationScreen /> },
          { path: '/practice/materials/:id/generate', element: <GenerationConfirmScreen /> },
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
