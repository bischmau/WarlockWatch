---
type: topic
---

# Demon Skin and restricted aura data

The helpful aura scan distinguishes confirmed absence from unavailable data. Demon Armor satisfies the missing-buff check. The active-mode indicator is specific to Demon Skin. When aura data is unavailable, the reminder can preserve an existing condition without starting a new warning solely from the missing data.

A readable successful self-cast during combat provides evidence when spell IDs in the aura scan are restricted. A cached readable aura instance ID lets an explicit removal event provide evidence of absence when the remaining spell IDs are unavailable. A readable scan supersedes those fallbacks. Leaving combat clears the self-cast fallback. Death and entering the world clear the cached armor state.

The HUD uses Forever's InsecureActionButtonTemplate so left-click can cast outside combat while the reminder stays movable and can still be dismissed in combat. PreClick resolves the currently displayed action and updates the spell attribute outside combat, including clearing it for a preview or a reminder without an action.
