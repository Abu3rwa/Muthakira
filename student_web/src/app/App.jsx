import { useEffect } from 'react';
import { Navigate, Outlet, RouterProvider, createBrowserRouter } from 'react-router-dom';
import { ForgotPasswordScreen, LoginScreen, RecoveryCodeScreen, SignupScreen, WelcomeScreen } from '../features/auth/AuthScreens.jsx';
import { OnboardingScreen } from '../features/auth/OnboardingScreen.jsx';
import { restoreSession, useSession } from '../features/auth/session.js';
import { HomeScreen } from '../features/home/HomeScreen.jsx';
import { LanguageScreen } from '../features/profile/LanguageScreen.jsx';
import { sendWaiting } from '../features/practice/practice.js';
import { AboutScreen, DiagnosticsScreen, ProfileScreen, SettingsScreen, SupportScreen } from '../features/profile/AccountScreens.jsx';
import { SubjectsScreen } from '../features/subjects/SubjectsScreen.jsx';
import { BlockedScreen, BrokenScreen, MaintenanceScreen, NotFoundScreen, PrivacyScreen, SplashScreen, TermsScreen } from '../features/system/SystemScreens.jsx';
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

/** Signing in and home come first; every other part of the app loads when it is opened. */
const activities = () => import('../features/activities/ActivityScreens.jsx');
const payments = () => import('../features/payments/PaymentScreens.jsx');
const receipt = () => import('../features/payments/SubmitReceiptScreen.jsx');
const wallet = () => import('../features/wallet/WalletScreens.jsx');
const exams = () => import('../features/exams/ExamScreens.jsx');
const practice = () => import('../features/practice/screens.js');
const subjects = () => import('../features/subjects/SubjectScreen.jsx');
const cards = () => import('../features/cards/CardsScreen.jsx');
const study = () => import('../features/cards/StudyScreen.jsx');
const deck = () => import('../features/cards/LessonCardsScreen.jsx');
const lessons = () => import('../features/subjects/LessonScreen.jsx');
const exercises = () => import('../features/exercises/screens.js');
const materials = () => import('../features/materials/MaterialScreens.jsx');
const screen = (load, name) => async () => ({ Component: (await load())[name] });

export const routes = [{
  element: <Root />,
  HydrateFallback: SplashScreen,
  errorElement: <BrokenScreen />,
  children: [
    { path: '/', element: <Start /> },
    {
      element: <VisitorsOnly />,
      children: [
        { path: '/onboarding', element: <OnboardingScreen /> },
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
        { path: '/activities', lazy: screen(activities, 'ActivityListScreen') },
        { path: '/activities/:id', lazy: screen(activities, 'ActivityDetailScreen') },
        { path: '/language', element: <LanguageScreen /> },
        { path: '/settings', element: <SettingsScreen /> },
        { path: '/support', element: <SupportScreen /> },
        { path: '/about', element: <AboutScreen /> },
        { path: '/diagnostics', element: <DiagnosticsScreen /> },
      ],
    },
    { path: '/activities/:id/play', lazy: screen(activities, 'ActivityPlayScreen') },
    {
      element: <RequireStudent />,
      children: [{
        element: <AppShell />,
        children: [
          { path: '/home', element: <HomeScreen /> },
          { path: '/subjects', element: <SubjectsScreen /> },
          { path: '/subjects/study', lazy: screen(study, 'StudyAllScreen') },
          { path: '/subjects/:id', lazy: screen(subjects, 'SubjectScreen') },
          { path: '/subjects/:id/study', lazy: screen(study, 'StudyScreen') },
          { path: '/subjects/:id/cards', lazy: screen(cards, 'CardsScreen') },
          { path: '/subjects/:id/lessons/:lessonId/cards', lazy: screen(deck, 'LessonCardsScreen') },
          { path: '/subjects/:id/lessons/:lessonId', lazy: screen(lessons, 'LessonScreen') },
          { path: '/subjects/:id/lessons/:lessonId/exercises', lazy: screen(exercises, 'ExerciseSessionScreen') },
          { path: '/subjects/:id/lessons/:lessonId/exercises/result/:attemptId', lazy: screen(exercises, 'ExerciseResultScreen') },
          { path: '/exams', lazy: screen(exams, 'ExamListScreen') },
          { path: '/exams/:id', lazy: screen(exams, 'ExamDetailScreen') },
          { path: '/exams/:id/paper', lazy: screen(exams, 'PaperScreen') },
          { path: '/exams/:id/keys', lazy: screen(exams, 'AnswerKeysScreen') },
          { path: '/practice', lazy: screen(practice, 'PracticeHubScreen') },
          { path: '/practice/adaptive', lazy: screen(practice, 'AdaptiveSetupScreen') },
          { path: '/practice/materials', lazy: screen(materials, 'MaterialsScreen') },
          { path: '/practice/materials/add', lazy: screen(materials, 'AddMaterialScreen') },
          { path: '/practice/materials/generations/:id', lazy: screen(materials, 'GenerationScreen') },
          { path: '/practice/materials/:id/generate', lazy: screen(materials, 'GenerationConfirmScreen') },
          { path: '/wallet', lazy: screen(wallet, 'WalletScreen') },
          { path: '/wallet/ledger', lazy: screen(wallet, 'LedgerScreen') },
        ],
      }, {
        // These cover the tabs on a phone, as in the phone app.
        element: <AppShell pushed />,
        children: [
          { path: '/practice/session/:attemptId/start', lazy: screen(practice, 'StartScreen') },
          { path: '/practice/session/:attemptId', lazy: screen(practice, 'SessionScreen') },
          { path: '/practice/session/:attemptId/result', lazy: screen(practice, 'ResultScreen') },
          { path: '/practice/adaptive/:attemptId', lazy: screen(practice, 'AdaptiveSessionScreen') },
          { path: '/profile', element: <ProfileScreen /> },
          { path: '/packages', lazy: screen(payments, 'PackagesScreen') },
          { path: '/payments', lazy: screen(payments, 'PaymentsScreen') },
          { path: '/payments/:id', lazy: screen(payments, 'PaymentDetailScreen') },
          { path: '/payments/:id/submit', lazy: screen(receipt, 'SubmitReceiptScreen') },
        ],
      }],
    },
    { path: '*', element: <NotFoundScreen /> },
  ],
}];

// No trailing slash, so the address also matches when typed as /app.
export const createRouter = () => createBrowserRouter(routes, { basename: import.meta.env.BASE_URL.replace(/\/$/, '') || '/' });
export const App = ({ router }) => <RouterProvider router={router} />;
