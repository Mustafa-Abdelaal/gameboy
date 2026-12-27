# Making a move fluid

How Welt's basic, light and heavy were brought closer to Honkai: Star Rail, and how to do the same to another hero.

## Worked example: Welt's shot table (written before building)

The clips themselves are fine: they are Star Rail's own, 60 poses a second, played evenly. What stops and starts is
what we put around them: the cane's path, the camera's path and the hit-stop (the short freeze of both bodies at a hit).
Seconds count from the start of the move. References: `inbox/welt/references/` (60 pictures a second).

| Move, moment | What the reference shows | What ours shows today (measured) | What ours will show |
|---|---|---|---|
| Basic 0.0-0.7 | camera drifts in and pans round him the whole time | camera slows to a stop at 0.7, then jolts away (2 m/s in one picture) | one drift in, no stop |
| Basic 0.2-0.7, cane swings up | one round swing that speeds up and slows down | six fixed speeds, nearly stops half way (113 deg/s between 230 and 1050) | one swing, one direction |
| Basic 0.7-0.85, cane raised | arm and cane keep floating a little | cane dead still | a slow float of a few degrees |
| Basic 0.95-1.8, cane planted | cane stands still; scarf, coat and camera go on | same cane; camera almost still from 1.45 (0.03 m/s) | camera eases back to the end, a push of air through the coat at the hit |
| Light 0.0-0.8, twirl and charge | cane goes round without a stop, body drifts, camera creeps in | cane still 0.07-0.18 and 0.53-0.78, camera stops three times | twirl on one curve, slow float while charging, camera one creep in |
| Light 0.8-1.05, arm whips across | cane follows the arm through, camera swings wide in 0.15 s | cane jumps 160 degrees in one picture at 1.02 | the same turn spread over the whip; same fast camera swing |
| Light 1.05-2.4, after the hits | body slows down, coat and scarf swing on, nothing freezes | everything exactly still for 0.2 s, then the cane is dead still | the enemy freezes, Welt goes on slowly; cane sinks a few degrees; air through the coat |
| Heavy 0.0-0.65, face shot | (the technique film has no face shot; Star Rail's close-ups always keep drifting) | nearly a photo from 0.3 to 0.55 | steady push in, coat and hair moving |
| Heavy 0.65-0.9, cane sweep | one hard sweep, whole body in it | same, fast and hard | unchanged |
| Heavy 0.9-1.4, the crush | camera rises and comes back without a stop | camera crawls, stops at 1.28, then leaps 2 m in 0.13 s | one move that speeds up into the hit |
| Heavy 1.4-2.5, after the hit | body and coat settle slowly, camera drifts on | all still for 0.2 s, camera almost still from 2.1 | the enemy freezes for the full time, Welt settles slowly through it; camera drifts to the end |
