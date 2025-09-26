%%%-------------------------------------------------------------------
%%% @author kk
%%% @doc
%%%
%%% @end
%%% Created : 29. mar 2025 21:57
%%%-------------------------------------------------------------------
-module(pollution).
-author("kk").

% Long == Longitude, Lat == Latitude

-record(measure, {type, time, value}).
-record(station, {name, coords, measures=[]}).

%% API
-export([create_monitor/0, add_station/3, add_value/5, add_value/3, remove_value/4, get_one_value/4, get_station_min/3,
  get_station_mean/3, get_daily_mean/3, get_minimum_pollution_station/2]).

create_monitor() -> [].

add_station(Name, {Long, Lat}, Monitor) ->
  Station = #station{name=Name, coords={Long, Lat}},
  case is_station_not_unique(Station, Monitor) of
    true -> {error, "Taka stacja już znajduje się w monitorze"};
    false ->
      [Station | Monitor]
  end.


add_value(StationIdent, Time, Type, Value, Monitor) ->
  Station = get_station(StationIdent, Monitor),
  case Station of
    false -> {error, "Podana stacja nie istnieje"};
    #station{measures=Measures} ->
      Measure = #measure{type=Type, time=Time, value=Value},
      case is_measure_not_unique(Measure, Measures) of
        true -> {error, "Podany pomiar został już zapisany dla podanej stacji"};
        false ->
          UpdatedStation = Station#station{measures=[Measure | Measures]},
          UpdatedMonitor = [Stat || Stat <- Monitor, Stat =/= Station],
          [UpdatedStation | UpdatedMonitor]
      end
  end.

add_value(StationIdent, Measure, Monitor) ->
  Station = get_station(StationIdent, Monitor),
  case Station of
    false -> {error, "Podana stacja nie istnieje"};
    #station{measures=Measures} ->
      case is_measure_not_unique(Measure, Measures) of
        true -> {error, "Podany pomiar został już zapisany dla podanej stacji"};
        false ->
          UpdatedStation = Station#station{measures=[Measure | Measures]},
          UpdatedMonitor = [Stat || Stat <- Monitor, Stat =/= Station],
          [UpdatedStation | UpdatedMonitor]
      end
  end.


remove_value(StationIdent, Time, Type, Monitor) ->
  Station = get_station(StationIdent, Monitor),
  case Station of
    false -> {error, "Podana stacja nie istnieje"};
    _ ->
      PreviousMeasures = Station#station.measures,
      UpdatedMeasures = [Measure || Measure = #measure{time=Time2, type=Type2} <- PreviousMeasures, Time =/= Time2 orelse Type =/= Type2],
      case UpdatedMeasures of
        PreviousMeasures -> {error, "Pomiar podanego typu lub o podanym czasie nie został wykonany na danej stacji"};
        _ ->
          UpdatedStation = Station#station{measures=UpdatedMeasures},
          UpdatedMonitor = [Stat || Stat <- Monitor, Stat =/= Station],
          [UpdatedStation | UpdatedMonitor]
      end
  end.


get_one_value(StationIdent, Time, Type, Monitor) ->
  Station = get_station(StationIdent, Monitor),
  case Station of
    false -> {error, "Podana stacja nie istnieje"};
    _ ->
      MeasureArray = [Measure || Measure = #measure{type=Type2, time=Time2} <- Station#station.measures, Time == Time2 andalso Type == Type2],
      case length(MeasureArray) of
        0 -> {error, "Pomiar o danym typie i czasie wykonania nie istnieje"};
        1 ->
          [Measure | _] = MeasureArray,
          Measure#measure.value
      end
  end.


get_station_min(StationIdent, Type, Monitor) ->
  Station = get_station(StationIdent, Monitor),
  case Station of
    false -> {error, "Podana stacja nie istnieje"};
    _ ->
      MeasureArray = [Measure || Measure = #measure{type=Type2} <- Station#station.measures, Type == Type2],
      case length(MeasureArray) of
        0 -> {error, "Pomiar o danym typie nie istnieje"};
        _ ->
          ValueArray = [Value || #measure{value=Value} <- MeasureArray],
          lists:min(ValueArray)
      end
  end.


% Tej funkcji nie było w poleceniu na stronie internetowej, ale była w testach, więc też ją napisałem
get_station_mean(StationIdent, Type, Monitor) ->
  Station = get_station(StationIdent, Monitor),
  case Station of
    false -> {error, "Podana stacja nie istnieje"};
    _ ->
      MeasureArray = [Measure || Measure = #measure{type=Type2} <- Station#station.measures, Type == Type2],
      case length(MeasureArray) of
        0 -> {error, "Pomiar o danym typie nie istnieje"};
        _ ->
          ValueArray = [Value || #measure{value=Value} <- MeasureArray],
          lists:sum(ValueArray) / length(ValueArray)
      end
  end.

get_daily_mean(Type, Time, Monitor) ->
  Measures = lists:foldl(fun(List1, List2) -> List1 ++ List2 end, [], [Measures || #station{measures=Measures} <- Monitor]),
  DailyValues = [Value || #measure{value=Value, type=Type2, time={Date, _}} <- Measures, Type == Type2 andalso Date == Time],
  case length(DailyValues) of
    0 -> {error, "Nie znaleziono pomiarów o zadanym typie i czasie"};
    _ -> lists:sum(DailyValues) / length(DailyValues)
  end.


get_minimum_pollution_station(Type, Monitor) -> get_minimum_pollution_station(Type, Monitor, infinity, "Brak stacji").


get_minimum_pollution_station(Type, Monitor=[#station{name=Name} | Tail], Minimum, MinimumName) ->
  MinValueForStation = get_station_min(Name, Type, Monitor),
  case MinValueForStation of
    {error, _} -> get_minimum_pollution_station(Type, Tail, Minimum, MinimumName);
    _ ->
      if Minimum == infinity orelse MinValueForStation < Minimum ->
        get_minimum_pollution_station(Type, Tail, MinValueForStation, Name);
        true -> get_minimum_pollution_station(Type, Tail, Minimum, MinimumName)
      end
  end;
get_minimum_pollution_station(_, [], _, MinimumName) -> MinimumName.


get_station(StationName, [#station{name=Name} = Station | _]) when StationName == Name -> Station;
get_station({Long, Lat}, [#station{coords={Long2, Lat2}} = Station | _]) when Long == Long2 andalso Lat == Lat2 -> Station;
get_station(StationIdent, [_|Tail]) -> get_station(StationIdent, Tail);
get_station(_, []) -> false.

is_measure_not_unique(#measure{time=Time, type=Type}, Measures) ->
  lists:any(fun(#measure{time=Time2, type=Type2}) -> Time == Time2 andalso Type == Type2 end, Measures).

is_station_not_unique(#station{name=Name, coords={Long, Lat}}, Monitor) ->
  lists:any(fun(#station{name=Name2, coords={Long2, Lat2}}) -> Name == Name2 orelse (Long == Long2 andalso Lat == Lat2) end, Monitor).
