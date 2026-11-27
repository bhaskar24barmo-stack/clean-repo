import { initializeApp, getApps, getApp } from 'firebase/app';
import { getAuth } from 'firebase/auth';
import { getFirestore } from 'firebase/firestore';

// Configuration for Firebase project your-firebase-project
const firebaseConfig = {
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY || 'your-firebase-api-key',
  authDomain: import.meta.env.VITE_FIREBASE_AUTH_DOMAIN || 'your-firebase-project.firebaseapp.com',
  projectId: 'your-firebase-project',
  storageBucket: import.meta.env.VITE_FIREBASE_STORAGE_BUCKET || 'your-firebase-project.firebasestorage.app',
  messagingSenderId: 'your-sender-id',
  appId: import.meta.env.VITE_FIREBASE_APP_ID || 'your-firebase-app-id65d27a',
};

// Singleton pattern to prevent re-initialization during HMR
export const firebaseApp = getApps().length > 0 ? getApp() : initializeApp(firebaseConfig);
export const firebaseAuth = getAuth(firebaseApp);
export const firestoreDb = getFirestore(firebaseApp);
