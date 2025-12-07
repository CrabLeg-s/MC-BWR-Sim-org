# TEMPLAR V2 (Minecraft BWR sim) Devlog

AKA CrabLeg's attempt at staying somewhat organized or something


![Core control panel](https://cdn.discordapp.com/attachments/1416344218292715641/1438967373129580585/image.png?ex=6918ce4c&is=69177ccc&hm=b53c74a68829c8449900a649f26863a99676499e3632201b6028674bf7943693&)

## Current monitor layout concept:

* Top monitor is used for annunciators - self explanatory.
* The main monitors are used mainly for output - all controls on these monitors shouldn't affect the actual simulation in any way (for example changing resolution, cycling through display options, focusing specific desired values etc...)
* The small monitors next to the terminals - these should have multiple tabs for controlling the simulation itself, or for displaying other less relevant information (mainly warning about control misinput). For example, one tab to manage control rods, one tab to show warnings/notifications (control rod blocks, status changes) or an autocontrol tab to modify PID values
* Terminals (computers) are used only for the graphing tool for now


## Variable naming

* Primary loop sections:
  * Reactor [rct_] <- Naming prefix: for example, reactor water inflow (from feedwater pumps) would be rct_water_in
  * Turbine [trb_]
  * Condenser [cnd_]
  * Condensate + feedwater system [fws_]

  Variable names will be listed in a drawio diagram
