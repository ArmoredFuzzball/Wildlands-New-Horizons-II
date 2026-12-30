# Runs as a player who just died. Does nothing if the game rule forgiveDeadPlayers is off.
scoreboard players set @s pigforgive.dead 0
execute store result score #rule pigforgive.tmp run gamerule forgiveDeadPlayers
# Repeat for 10 ticks: a piglin holds on to a dead target for a moment and would get angry again.
execute if score #rule pigforgive.tmp matches 1 run scoreboard players set @s pigforgive.time 10
