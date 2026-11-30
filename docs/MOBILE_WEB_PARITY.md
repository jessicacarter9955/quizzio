# Mobile web parity preview
Base: wordweaver-pattern-favorites-difficulty (native home). Web data snapshot: quizlab-yellow-web-pages bfe22fc1949425171eb0936573aefdc149bb1563. The web payload is copied by Git blob and is not fetched at runtime.
The CI builds the legacy verified corpus first, then imports the published web vocabulary, including phrases and romanized language variants. A pair/category coverage report is emitted with the release.
Native home layout retained; palette switched to yellow/cream/black and Poppins bundled during build. Native Patterns, Saved, Phrases and Stats are accessible. Ratings save words and are shared across native quiz, collections and mnemonic.
Outstanding full parity checks: compare all rendered web/mobile pages, word cloud and advanced pattern trie/printing/speech behavior, exact stats definitions, existing account progress migration and device QA. The new APK is a preview until CI and manual QA pass.
