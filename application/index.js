const express = require('express');
const axios = require('axios');

const app = express();
const port = process.env.PORT || 8080;

const METADATA_URL = 'http://metadata.google.internal/computeMetadata/v1/instance/zone';
const METADATA_OPTIONS = { headers: { 'Metadata-Flavor': 'Google' }, timeout: 2000 };

/**
 * Reads the region from the Google Cloud metadata server.
 * @returns {Promise<string>} The region, or "unknown" outside Google Cloud.
 */
async function getRegion() {
  try {
    const response = await axios.get(METADATA_URL, METADATA_OPTIONS);
    // Response format: projects/PROJECT_NUMBER/zones/us-central1-a
    const zone = response.data.split('/').pop();
    return zone.slice(0, -2);
  } catch (error) {
    console.error('Could not read the region from the metadata server:', error.message);
    return 'unknown';
  }
}

app.get('/healthz', (req, res) => res.send('ok'));

app.get('/', async (req, res) => {
  const region = await getRegion();
  res.send(`<h1>Hello from GKE Autopilot</h1>\n<h2>Region: ${region}</h2>\n`);
});

app.listen(port, () => {
  console.log(`Listening on port ${port}`);
});
