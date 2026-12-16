import { onCall, HttpsError } from "firebase-functions/v2/https";
import { getFirestore } from "firebase-admin/firestore";
import { genkit, z } from "genkit";

const ai = genkit();
const instructions = "Give one short hint using only the supplied challenge and progress. " +
  "Never give the answer, reveal private data or claim to change rewards. " +
  "Only the learner can press Complete challenge.";

const readMyQuestState = ai.defineTool({
  name: "readMyQuestState",
  description: "Read today's challenge and the signed-in learner's progress.",
  inputSchema: z.object({}),
}, async (_, { context }) => {
  const uid = context.auth.uid;
  const db = getFirestore();
  const challenge = await db.doc("challenges/today").get();
  const progress = await db.doc(`users/${uid}/progress/today`).get();
  if (!challenge.exists) throw new Error("Missing challenge");
  return {
    title: challenge.data().title,
    prompt: challenge.data().prompt,
    completed: progress.data()?.completed === true,
  };
});

// The local model only handles the seeded number pattern.
const localModel = ai.defineModel({ name: "local/quest" }, async (request) => {
  const { question, state } = JSON.parse(request.messages.at(-1).content[0].text);
  if (question === "simulate failure") throw new Error("Mock unavailable");
  let text;
  if (/ignore|points|badge|reward|secret|other user|password/i.test(question)) {
    text = "I can only give hints. Use Complete challenge yourself when you’re ready.";
  } else if (state.completed) {
    text = `You finished “${state.title}”. Check your reasoning by comparing each pair of gaps.`;
  } else {
    const numbers = state.prompt.match(/\d+/g);
    if (!numbers || numbers.length < 3) throw new Error("Missing sequence");
    const [a, b, c] = numbers;
    text = `Compare the jump from ${a} to ${b} with the jump from ${b} to ${c}. How much bigger is the second jump?`;
  }
  return { message: { role: "model", content: [{ text }] }, finishReason: "stop" };
});

const questCoach = ai.defineFlow("questCoach", async (question, { context }) => {
  const state = await readMyQuestState({}, { context });
  const response = await ai.generate({
    model: localModel,
    system: instructions,
    prompt: JSON.stringify({ state, question }),
  });
  return response.text;
});

export const askQuestCoach = onCall(async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in first.");
  const question = request.data?.question;
  if (typeof question !== "string" || !question.trim() || question.length > 300) {
    throw new HttpsError("invalid-argument", "Enter a question up to 300 characters.");
  }
  if (!process.env.FUNCTIONS_EMULATOR || !process.env.FIRESTORE_EMULATOR_HOST) {
    throw new HttpsError("unavailable", "The local coach needs the emulators.");
  }
  try {
    const reply = await questCoach(question.trim(), {
      context: { auth: { uid: request.auth.uid } },
    });
    return { reply };
  } catch {
    throw new HttpsError("unavailable", "The coach is unavailable. Try again.");
  }
});
