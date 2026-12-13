# Art and credits

The project owner supplied the original **Crimson Sentinel** model created with [Meshy](https://www.meshy.ai/). The game splits and simplifies the original surface into articulated pieces, preserves its red palette and retargets Meshy walk and run cycles to the segmented body. The hourglass, swift and scarab also come from Meshy. They were simplified and recolored for the office. The [asset build notes](engineering.md#rebuilding-the-art) identify each source model by digest.

**Two Punches, One Minute**, **The Other Window** and the eight department pieces in [Eight Rooms at 17:59](audio.md#eight-rooms-at-1759) are original compositions for Ante Motum. The upright piano, strings, vibraphone and selected percussion use individual CC0 notes from the [Versilian Community Sample Library](https://github.com/sgossner/VCSL) and [VSCO 2 Community Edition](https://versilian-studios.com/vsco-community/). The [manifest](../tools/audio/notes.json) identifies the source and revision of each note. The bass, clock and material sounds combine synthesis, those recordings and original room responses. The [audio guide](audio.md) explains the recordings, the live fallback using Roblox’s built-in sounds and publishing permissions.

The [Night Clerks](audio.md#night-clerks) cast uses synthetic English speech. [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) publishes its model weights under Apache 2.0. The [voice renderer](../tools/audio/voices.py) blends its [voice styles](https://huggingface.co/hexgrad/Kokoro-82M/blob/main/VOICES.md) locally through [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx). Each role has its own blend, pacing and pitch. The model files stay outside the repository and the game.

The reference walkthroughs informed staging, pacing and color choices. The place contains no footage, dialogue recordings, score or sound effects from them.

## Before release

Keep Meshy credited in the experience description. The subscription tier and sharing settings at generation time have not been verified. Check the original account records against [Meshy’s ownership guidance](https://help.meshy.ai/en/articles/10137554-what-is-the-ownership-of-the-generated-models). Paid-plan ownership depends on the source rights and Meshy Community publication status. For any applicable free-plan assets, retain the attribution and modification notes above and include the following credit.

> Model created with [Meshy](https://www.meshy.ai/) – [CC BY 4.0 License](https://creativecommons.org/licenses/by/4.0/).

The owners reserve their rights in original Ante Motum work. This repository grants no general reuse license. Third-party materials retain their respective terms.

[Back to Ante Motum](../README.md)
