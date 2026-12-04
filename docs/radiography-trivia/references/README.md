# RadQuiz source design references

Two original user-supplied PNGs are the authoritative design targets. Do not substitute generated screenshots or claim pixel-perfect without comparisons.

| Target filename | Dimensions | Bytes | SHA-256 |
|---|---|---:|---|
| reference-login-leaderboard-play.png | 1600 × 1200 | 738132 | `6b4fcdd781b7d10031e3c2e9ed497ac9c271c45516d70f0e249c028c4b922ca9` |
| reference-full-flow.png | 1200 × 800 | 736242 | `768de511270d8916dd5149e73fb86298b765584e2e238145e62e4872c69bdca9` |

## Design requirements
- Match login, leaderboard and Let's Play geometry, gradients, typography, spacing, rounded cards, icons, podium and visual hierarchy. The second reference also covers question screen, reward, friends and daily challenge.
- Adapt only content to radiography and keep review, exam and competitive play; do not introduce unnecessary travel levels or shop/economy features. Keep English (US) default and IT/ES/FR/DE app localization only.
- All demo login buttons enter the app; no production OAuth implied.
- QA: actual emulator screenshots, matched crops per screen, side-by-side reference/current and measured pixel differences with masks for intentional content differences. Use Parking QA tooling / PixelRAG if available. Do not record video at this stage.
- The hashes above identify the original files; their presence must be checked independently before claiming PNG upload complete.
