feed_flow = comm_manager.getOutput("rct/water_inflow.txt", 1)

steam_flow = feed_flow

comm_manager.sendOutput("rct/steam_outflow.txt", 1, steam_flow)