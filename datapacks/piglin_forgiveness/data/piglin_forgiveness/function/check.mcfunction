# Runs as an angry piglin. Overwriting a value with an identical one counts as a failure,
# so #other is 0 only when this piglin is angry at the player who died.
data modify storage piglin_forgiveness:tmp compare set from storage piglin_forgiveness:tmp player
execute store success score #other pigforgive.tmp run data modify storage piglin_forgiveness:tmp compare set from entity @s AngryAt
# Remove AngryAt first: every data change reloads the piglin, which targets the player again while AngryAt is there.
execute if score #other pigforgive.tmp matches 0 run data remove entity @s AngryAt
execute if score #other pigforgive.tmp matches 0 run data modify entity @s AngerTime set value 0
