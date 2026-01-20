// @ts-nocheck
import * as functions from "firebase-functions";
import fetch from "node-fetch";

// Cloud Function pe care o va apela aplicația Flutter
export const analyzeIngredient = functions.https.onRequest(async (req, res) => {
  try {
    // citim cheia OpenAI din config-ul Firebase
    const config: any = functions.config();
    const apiKey: string | undefined = config.openai?.key;

    if (!apiKey) {
      res.status(500).send("Missing OpenAI API key");
      return;
    }

    const ingredientImageBase64 = req.body?.imageBase64 as string | undefined;

    if (!ingredientImageBase64) {
      res.status(400).send("Missing imageBase64");
      return;
    }

    // prompt simplu, fara diacritice, ca sa nu ne mai bata capul cu encoding
    const prompt = [
      "Analizeaza imaginea ingredientului si intoarce rezultatul in format JSON strict:",
      "{",
      '  "ingredient": {',
      '    "name": "",',
      '    "nameRo": "",',
      '    "confidence": 0.0',
      "  },",
      '  "recipes": []',
      "}",
    ].join("\n");

    const response = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "gpt-4.1-mini",
        input: prompt,
        image: ingredientImageBase64,
      }),
    });

    const data = await response.json();

    // trimitem raspunsul inapoi la aplicatia Flutter
    res.status(200).send(data);
    return;
  } catch (err) {
    console.error("Eroare la functia OpenAI:", err);
    res.status(500).send("Server error");
    return;
  }
});
