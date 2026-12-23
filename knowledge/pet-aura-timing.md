---
type: topic
---

# Pet aura timing

Pet presence and pet buff coverage are separate conditions. Blood Pact or Paranoia is expected only if the active pet's spellbook lists a supported spell. The addon checks the resulting helpful aura on the player and accepts any configured rank.

The missing or dead pet alert uses the last successful summon saved per character, provided the spell is still learned. Without a usable saved summon, the alert offers a cast only when exactly one summon spell is learned. Pet aura alerts can be dismissed.

The pet or spellbook can update before the aura arrives. A newly confirmed missing aura therefore starts a one-second timer before issuing a warning. A changed expected buff or aura result cancels the pending timer. Restricted aura data does not start a new missing-buff warning, but can preserve an existing warning for the same buff until the result becomes readable.
