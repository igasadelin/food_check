import express from "express";
import dotenv from "dotenv";

dotenv.config();

const app = express();
app.use(express.json({ limit: "25mb" }));

app.get("/", (req, res) => res.status(200).send("OK"));
app.get("/health", (req, res) => res.json({ ok: true }));

function guessMimeFromBase64(b64) {
  if (b64.startsWith("/9j/")) return "image/jpeg";
  if (b64.startsWith("iVBORw0")) return "image/png";
  if (b64.startsWith("R0lGOD")) return "image/gif";
  if (b64.startsWith("UklGR")) return "image/webp";
  return "image/jpeg";
}

// Extrage textul din Responses API (robust)
function extractOutputText(respJson) {
  const out = respJson?.output;
  if (!Array.isArray(out)) return "";

  let text = "";
  for (const item of out) {
    const content = item?.content;
    if (!Array.isArray(content)) continue;
    for (const c of content) {
      // tipic: { type: "output_text", text: "..." }
      if (typeof c?.text === "string") text += c.text;
      // uneori: { type: "output_text", content: [{text: "..."}] } (rar)
      if (Array.isArray(c?.content)) {
        for (const cc of c.content) {
          if (typeof cc?.text === "string") text += cc.text;
        }
      }
    }
  }
  return text.trim();
}

function safeJsonParseMaybe(text) {
  // try direct
  try {
    return JSON.parse(text);
  } catch {}

  // fallback: ia primul obiect JSON { ... }
  const firstBrace = text.indexOf("{");
  const lastBrace = text.lastIndexOf("}");
  if (firstBrace !== -1 && lastBrace !== -1 && lastBrace > firstBrace) {
    const slice = text.slice(firstBrace, lastBrace + 1);
    try {
      return JSON.parse(slice);
    } catch {}
  }

  return null;
}

app.post("/analyze-ingredient", async (req, res) => {
  try {
    const apiKey = process.env.OPENAI_API_KEY;
    if (!apiKey) {
      return res.status(500).json({ error: "Missing OPENAI_API_KEY in .env" });
    }

    const raw = String(req.body?.imageBase64 ?? "").trim();
    if (!raw || raw.length < 50) {
      return res.status(400).json({ error: "Missing/invalid imageBase64" });
    }

    const dataUrl = raw.startsWith("data:")
      ? raw
      : `data:${guessMimeFromBase64(raw)};base64,${raw}`;

    const prompt = [
      "Returneaza STRICT JSON (fara text extra).",
      "Schema:",
      "{",
      '  "ingredient": {',
      '    "name": "english name",',
      '    "nameRo": "romanian name",',
      '    "confidence": 0.0',
      "  },",
      '  "recipes": [',
      "    {",
      '      "name": "english recipe name",',
      '      "nameRo": "romanian recipe name",',
      '      "shortReason": "de ce e potrivita reteta (1 propozitie)"',
      "    }",
      "  ]",
      "}",
      "",
      "Reguli:",
      "- confidence intre 0 si 1.",
      "- maximum 5 retete.",
      "- daca nu esti sigur, recipes = [].",
    ].join("\n");

    const body = {
      model: "gpt-4.1-mini",
      input: [
        {
          role: "user",
          content: [
            { type: "input_text", text: prompt },
            { type: "input_image", image_url: dataUrl },
          ],
        },
      ],
    };

    const r = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${apiKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(body),
    });

    const resp = await r.json();

    if (!r.ok) {
      return res.status(r.status).json({
        error: "OpenAI responses error",
        status: r.status,
        details: resp,
      });
    }

    const text = extractOutputText(resp);
    const parsed = safeJsonParseMaybe(text);

    if (!parsed || typeof parsed !== "object") {
      return res.status(502).json({
        error: "Model did not return valid JSON",
        debugText: text.slice(0, 800),
      });
    }

    // Normalizează (ca Flutter-ul tău să nu crape)
    const ingredient =
      parsed.ingredient && typeof parsed.ingredient === "object"
        ? parsed.ingredient
        : { name: "", nameRo: "", confidence: 0.0 };

    const recipes = Array.isArray(parsed.recipes) ? parsed.recipes : [];

    return res.status(200).json({ ingredient, recipes });
  } catch (e) {
    console.error(e);
    return res.status(500).json({ error: "Server error", details: String(e) });
  }
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
  console.log(`Backend running on http://localhost:${PORT}`);
  console.log(`ENV KEY: ${process.env.OPENAI_API_KEY ? "OK" : "NO_KEY"}`);
});
