import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

process.env.FIRESTORE_EMULATOR_HOST = "127.0.0.1:8283";
initializeApp({ projectId: "demo-cloud-quest" });
const db = getFirestore();
await db.doc("challenges/today").set({
  title: "The missing number",
  prompt: "Find the next number in 2, 5, 9, 14, 20. Explain how the pattern changes at each step.",
});
console.log("Seeded challenges/today in the Firestore emulator.");
await db.terminate();
