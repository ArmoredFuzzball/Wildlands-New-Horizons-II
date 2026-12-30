# Runs as the dead player, for every loaded zombified piglin that is angry at someone.
scoreboard players remove @s pigforgive.time 1
data modify storage piglin_forgiveness:tmp player set from entity @s UUID
execute as @e[type=minecraft:zombified_piglin] if data entity @s AngryAt run function piglin_forgiveness:check
