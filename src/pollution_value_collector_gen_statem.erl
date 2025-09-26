%%%-------------------------------------------------------------------
%%% @author kk
%%% @copyright (C) 2025, <COMPANY>
%%% @doc
%%%
%%% @end
%%% Created : 27. kwi 2025 09:41
%%%-------------------------------------------------------------------
-module(pollution_value_collector_gen_statem).
-author("kk").

-behaviour(gen_statem).

%% API
-export([start_link/0, start_link/1, set_station/1, add_value/3, store_data/0, get_monitor/0]).

%% gen_statem callbacks
-export([init/1, format_status/1, station_name_not_set/3, terminate/3, station_set/3,
         code_change/4, callback_mode/0, handle_event/4]).

-define(SERVER, ?MODULE).

-record(state, {monitor, stationIdent="", measures=[]}).
-record(measure, {type, time, value}).

%%%===================================================================
%%% API
%%%===================================================================

%% @doc Creates a gen_statem process which calls Module:init/1 to
%% initialize. To ensure a synchronized start-up procedure, this
%% function does not return until Module:init/1 has returned.
start_link() ->
    gen_statem:start_link({local, ?SERVER}, ?MODULE, pollution:create_monitor(), []).
start_link(Monitor) -> gen_statem:start_link({local, ?SERVER}, ?MODULE, Monitor, []).

set_station(StationIdent) -> gen_statem:cast(?SERVER, {set_station, StationIdent}).

add_value(Type, Time, Value) ->
    Measure = #measure{type=Type, time=Time, value=Value},
    gen_statem:cast(?SERVER, {add_value, Measure}).

store_data() -> gen_statem:cast(?SERVER, store_data).

get_monitor() -> gen_statem:call(?SERVER, get_monitor).

%%%===================================================================
%%% gen_statem callbacks
%%%===================================================================

%% @private
%% @doc Whenever a gen_statem is started using gen_statem:start/[3,4] or
%% gen_statem:start_link/[3,4], this function is called by the new
%% process to initialize.
init(Monitor) ->
    {ok, station_name_not_set, #state{monitor=Monitor}}.

%% @private
%% @doc This function is called by a gen_statem when it needs to find out
%% the callback mode of the callback module.
callback_mode() ->
    state_functions.

%% @private
%% @doc Called (1) whenever sys:get_status/1,2 is called by gen_statem or
%% (2) when gen_statem terminates abnormally.
%% This callback is optional.
format_status(_Opt) ->
    Status = some_term,
    Status.

%% @private
%% @doc There should be one instance of this function for each possible
%% state name.  If callback_mode is state_functions, one of these
%% functions is called when gen_statem receives and event from
%% call/2, cast/2, or as a normal process message.
station_name_not_set({call, From}, get_monitor, State) ->
    {keep_state_and_data, [{reply, From, State#state.monitor}]};
station_name_not_set(_EventType, {set_station, StationIdent}, State) ->
    NewState = State#state{stationIdent = StationIdent},
    {next_state, station_set, NewState}.


station_set({call, From}, get_monitor, State) ->
    {keep_state_and_data, [{reply, From, State#state.monitor}]};
station_set(_EventType, {add_value, Measure}, State=#state{measures=Measures}) ->
    NewMeasures = [Measure | Measures],
    NewState = State#state{measures=NewMeasures},
    {next_state, station_set, NewState};
station_set(_EventType, store_data, State=#state{monitor=Monitor, stationIdent=StationIdent, measures=Measures}) ->
    NewMonitor = station_adder(Monitor, StationIdent, Measures),
    NewState = State#state{monitor=NewMonitor, stationIdent="", measures=[]},
    {next_state, station_name_not_set, NewState}.


station_adder(Monitor, StationIdent, [Measure | OtherMeasures]) ->
    NewMonitor = pollution:add_value(StationIdent, Measure, Monitor),
    case NewMonitor of
        {error, Message} -> io:format("~p~n", [Message]), Monitor;
        _ -> station_adder(NewMonitor, StationIdent, OtherMeasures)
    end;
station_adder(Monitor, _, []) -> Monitor.

%% @private
%% @doc If callback_mode is handle_event_function, then whenever a
%% gen_statem receives an event from call/2, cast/2, or as a normal
%% process message, this function is called.
handle_event({call, From}, get_monitor, _StateName, #state{monitor=Monitor}) ->
    {keep_state_and_data, [{reply, From, Monitor}]}.

%% @private
%% @doc This function is called by a gen_statem when it is about to
%% terminate. It should be the opposite of Module:init/1 and do any
%% necessary cleaning up. When it returns, the gen_statem terminates with
%% Reason. The return value is ignored.
terminate(_Reason, _StateName, _State) ->
    ok.

%% @private
%% @doc Convert process state when code is changed
code_change(_OldVsn, StateName, State, _Extra) ->
    {ok, StateName, State}.

%%%===================================================================
%%% Internal functions
%%%===================================================================
