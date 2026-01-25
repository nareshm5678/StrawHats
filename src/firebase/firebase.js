// Import the functions you need from the SDKs you need
import { initializeApp } from "firebase/app";
import { getAnalytics } from "firebase/analytics";
import { getFirestore } from "firebase/firestore";
import { getAuth } from "firebase/auth";

// TODO: Add SDKs for Firebase products that you want to use
// https://firebase.google.com/docs/web/setup#available-libraries

// Your web app's Firebase configuration
// For Firebase JS SDK v7.20.0 and later, measurementId is optional
const firebaseConfig = {
  apiKey: "AIzaSyBj2I7EqxoYJPEIGcUfx7jXBTLXQTWKsi8",
  authDomain: "spendception.firebaseapp.com",
  projectId: "spendception",
  storageBucket: "spendception.firebasestorage.app",
  messagingSenderId: "700196743399",
  appId: "1:700196743399:web:9903dbedc05ff281ff1a42",
  measurementId: "G-6E331BQQ2E"
};

// Initialize Firebase
const app = initializeApp(firebaseConfig);
const analytics = getAnalytics(app);
const db = getFirestore(app);
const auth = getAuth(app);

export async function printTokenInConsole() {
  const user = auth.currentUser;
  if (!user) {
    throw new Error("No authenticated user found.");
  }
  const token = await user.getIdToken(true); // force refresh
  console.log("✅ Firebase ID Token:", token);
  return token;
}

export { app, analytics, db, auth };