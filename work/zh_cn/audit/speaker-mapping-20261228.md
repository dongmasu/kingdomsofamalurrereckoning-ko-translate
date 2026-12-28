# Quest speaker evidence, 2026-12-28

`build_dialogue_voice_index.py` reads 530 `references/data/unpacked/*.quest_bxml`
assets, `symbol_table_globalobjectref.bin`, `symbol_table_voicetype.bin` and
the default 8-byte keys. No dialogue text or prior attribution is used.
The output is `../translation-reference/classification/dialogue-voice-index.tsv`.

## Review rule

Group by `object_symbol`, then `asset`, `node`, `line` (zero-based, not
global playback order). Start with nonempty `id`, `evidence=npc_condition`,
`id_npc_count=id_voice_count=npc_voice_count=1`: 23,991 distinct IDs.
These are candidates, not a decoded runtime speaker assignment. A condition
could refer to another actor; only its leading operand is read. Do not merge
aliases or infer identity from shared voice types. `unique_voice_label` is a
weaker name hint, not an object reference.

## Layout and checks

Little-endian words at 0x34/38/3c locate the node array, count and section
end. Each 112-byte node has a prompt key at +0, topic at +8, voice at +24,
condition pointer/size at +96/100, and response pointer/count at +104/108.
The condition starts with a 16-bit payload length. After initial 04/05 bytes,
09 plus a 32-bit global reference can identify an NPC symbol. Other expressions
are not searched for incidental byte matches. Each 64-byte response starts
with its localization key; +20/24 points to one record whose second word
agrees with the node voice in all 54,157 occurrences. This agreement validates
the layout, not the NPC attribution.

52,897 occurrences match 35,619 default IDs. The remaining 1,260 retain
raw keys (one zero); blank IDs must not be joined. 25,151 IDs have NPC
conditions across 767 symbols; 23302, 32635 and 42675 each reference multiple
NPCs. 15 symbols associated with matched IDs have multiple voice values.
Of 5,453 matched NPC occurrences with unique voice labels, 5,142 contain
the label suffix in the object symbol. This is a spelling check, not accuracy.

## SQ26 correction

In `545731.quest_bxml`, 92 responses reference `npc_poe_ljo_faitirscath`
(545989, default01), 24 reference `npc_poe_ljo_firstscath` (545953, wise).
Node 60 (44291, 59497) has no recognized leading NPC. Node 6 contains
37219 then 8617; node 66 contains 31473 then 55987. Contrary to the earlier
text-only attribution, 28044 in node 61 points to Faitir, not First.
The original review and translation were not overwritten.
