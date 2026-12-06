extends Node
## EVENTS — the game's "radio station".
##
## Instead of every system knowing about every other system, they shout
## news on this shared radio ("a block was broken!") and anyone who cares
## can listen. This is called a "signal bus" and it keeps code tidy.
##
## Shout:   Events.block_broken.emit("oak_tree", cell)
## Listen:  Events.block_broken.connect(_on_block_broken)

signal item_collected(item_id: String, count: int)
signal item_crafted(item_id: String, count: int)
signal block_placed(block_id: String, cell: Vector2i)
signal block_broken(block_id: String, cell: Vector2i)
signal creature_defeated(creature_id: String)
signal player_damaged(amount: int)
signal player_died
signal night_started(day_number: int)
signal day_started(day_number: int)
signal shelter_changed(is_sheltered: bool)
signal journal_updated
signal chapter_completed(title: String)
signal toast(text: String)
