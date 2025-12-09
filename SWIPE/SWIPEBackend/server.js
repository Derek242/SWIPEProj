const express = require('express');
const cors = require('cors');
require('dotenv').config();
const vision = require('@google-cloud/vision');

const visionClient = new vision.ImageAnnotatorClient();
// env var GOOGLE_APPLICATION_CREDENTIALS tells it where the JSON is

const app = express();
// Simple in-memory cache for tags 
const tagCache = new Map();

// Allow JSON bodies and cross-origin requests (from your app)
app.use(cors());
app.use(express.json({ limit: '100mb' }));

// Simple health check
app.get('/ping', (req, res) => {
  res.json({ message: 'SWIPE backend is alive' });
});


// --- simple text matching helpers ---

function normalizeText(str) {
  return String(str)
    .toLowerCase()
    .replace(/[^a-z0-9\s]/g, ' ')
    .trim();
}

function tokenSet(str) {
  const base = normalizeText(str)
    .split(/\s+/)
    .filter(Boolean);

  const set = new Set();

  for (const t of base) {
    set.add(t);
    // crude singular: cats -> cat, dogs -> dog, etc.
    if (t.endsWith('s') && t.length > 3) {
      set.add(t.slice(0, -1));
    }
  }

  return set;
}

function labelsMatchQuery(labels, query) {
  const qTokens = tokenSet(query);
  if (qTokens.size === 0) return false;

  for (const label of labels || []) {
    const lTokens = tokenSet(label);
    for (const tok of lTokens) {
      if (qTokens.has(tok)) {
        return true;
      }
    }
  }
  return false;
}


// Vision search endpoint
app.post('/vision/search', async (req, res) => {
  try {
    const { query, photos } = req.body || {};

    if (!query || !Array.isArray(photos) || photos.length === 0) {
      return res.status(400).json({ error: 'Missing query or photos array' });
    }

    const lowerQuery = query.toLowerCase();
    const results = [];

    for (const photo of photos) {
      const { id, imageBase64 } = photo;
      if (!id || !imageBase64) continue;

      let labels;

      //Check cache first
      const cached = tagCache.get(id);
      if (cached) {
        console.log(`[CACHE HIT] photo ${id}`);
        labels = cached.labels;
        cached.lastUsed = Date.now();
      } else {
          console.log(`[CACHE MISS] photo ${id} → calling Vision`);

          const base64Data = imageBase64.replace(/^data:image\/\w+;base64,/, '');

          const [visionResult] = await visionClient.labelDetection({
            image: { content: Buffer.from(base64Data, 'base64') },
          });

          labels = (visionResult.labelAnnotations || []).map(l =>
            l.description.toLowerCase()
          );

          console.log(`Labels for ${id}:`, labels); // testing

          tagCache.set(id, {
            labels,
            lastUsed: Date.now(),
          });
        }

      //Match query against labels and vice versa
      const isMatch = labelsMatchQuery(labels, query);

      if (isMatch) {
        const topScore = 0.9; // changeable w real scoring logic
        results.push({
          id,
          score: topScore,
          labels,
        });
      }
    }

    console.log('Received query:', query, 'with photos:', photos?.length || 0);
    console.log('Returning matches:', results.length);

    results.sort((a, b) => b.score - a.score);
    res.json({ results });
  } catch (err) {
    console.error('Vision search error:', err);
    res.status(500).json({ error: 'Vision search failed' });
  }
});





const PORT = process.env.PORT || 4000;
app.listen(PORT, () => {
  console.log('====================================');
  console.log(` SWIPE backend listening on port ${PORT}`);
  console.log(` ➜ Local:  http://localhost:${PORT}`);
  console.log('====================================');
});

