%%%-------------------------------------------------------------------
%%% @author kk
%%% @copyright (C) 2025, <COMPANY>
%%% @doc
%%% @end
%%%-------------------------------------------------------------------
-module(pollution_gen_server).

-behaviour(gen_server).

-export([start_link/0]).
-export([init/1, handle_call/3, handle_cast/2, handle_info/2, terminate/2,
  code_change/3, crash/0, add_station/2, add_value/4, remove_value/3, get_daily_mean/2, get_minimum_pollution_station/1,
  get_one_value/3, get_station_mean/2, get_station_min/2, get_monitor/0]).

-define(SERVER, ?MODULE).

%%%===================================================================
%%% Spawning and gen_server implementation
%%%===================================================================

start_link() ->
  gen_server:start_link({local, ?SERVER}, ?MODULE, [], []).

init([]) ->
  {ok, pollution:create_monitor()}.

handle_call(CallArguments, _From, Monitor) ->
  CallResults = case CallArguments of
                  {get_one_value, StationIdent, Time, Type} -> pollution:get_one_value(StationIdent, Time, Type, Monitor);
                  {get_station_min, StationIdent, Type} -> pollution:get_station_min(StationIdent, Type, Monitor);
                  {get_station_mean, StationIdent, Type} -> pollution:get_station_mean(StationIdent, Type, Monitor);
                  {get_daily_mean, Type, Time} -> pollution:get_daily_mean(Type, Time, Monitor);
                  {get_minimum_pollution_station, Type} -> pollution:get_minimum_pollution_station(Type, Monitor);
                  get_monitor -> Monitor
                end,
  case CallResults of
    {error, Message} -> {reply, Message, Monitor};
    Value -> {reply, Value, Monitor}
  end.

handle_cast(CastArguments, Monitor) ->
  CastResult = case CastArguments of
                  {add_station, Name, {Long, Lat}} -> pollution:add_station(Name, {Long, Lat}, Monitor);
                  {add_value, StationIdent, Time, Type, Value} -> pollution:add_value(StationIdent, Time, Type, Value, Monitor);
                  {remove_value, StationIdent, Time, Type} -> pollution:remove_value(StationIdent, Time, Type, Monitor);
                  crash -> nonexistent:function()
                end,
  case CastResult of
    {error, Message} -> io:format("~p~n", [Message]), {noreply, Monitor};
    _ -> {noreply, CastResult}
  end.


handle_info(_Info, Monitor) ->
  {noreply, Monitor}.

terminate(_Reason, _Monitor) ->
  ok.

code_change(_OldVsn, Monitor, _Extra) ->
  {ok, Monitor}.

% API

crash() -> gen_server:cast(?MODULE, crash).
add_station(Name, {Long, Lat}) -> gen_server:cast(?MODULE, {add_station, Name, {Long, Lat}}).
add_value(StationIdent, Time, Type, Value) -> gen_server:cast(?MODULE, {add_value, StationIdent, Time, Type, Value}).
remove_value(StationIdent, Time, Type) -> gen_server:cast(?MODULE, {remove_value, StationIdent, Time, Type}).

get_one_value(StationIdent, Time, Type) -> gen_server:call(?MODULE, {get_one_value, StationIdent, Time, Type}).
get_station_min(StationIdent, Type) -> gen_server:call(?MODULE, {get_station_min, StationIdent, Type}).
get_station_mean(StationIdent, Type) -> gen_server:call(?MODULE, {get_station_mean, StationIdent, Type}).
get_daily_mean(Type, Time) -> gen_server:call(?MODULE, {get_daily_mean, Type, Time}).
get_minimum_pollution_station(Type) -> gen_server:call(?MODULE, {get_minimum_pollution_station, Type}).
get_monitor() -> gen_server:call(?MODULE, get_monitor).
