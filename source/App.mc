import Toybox.Application;
import Toybox.Lang;
import Toybox.Position;
import Toybox.WatchUi;

class ParcoursApp extends Application.AppBase {
    var uploader as Uploader = new Uploader();
    private var _accuracy as Number = -1;

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
        Position.enableLocationEvents(Position.LOCATION_CONTINUOUS, method(:onPosition));
        uploader.flush();
    }

    function onStop(state as Dictionary?) as Void {
        Position.enableLocationEvents(Position.LOCATION_DISABLE, method(:onPosition));
    }

    function onPosition(info as Position.Info) as Void {
        if (info.accuracy != _accuracy) {
            _accuracy = info.accuracy;
            WatchUi.requestUpdate();
        }
    }

    function getInitialView() as [WatchUi.Views] or [WatchUi.Views, WatchUi.InputDelegates] {
        var saved = Storage.getValue("round") as Array?;
        var round = saved == null
            ? new Round([] as Array<Number>, [] as Array<Number>)
            : new Round(saved[0] as Array<Number>, saved[1] as Array<Number>);
        if (saved != null && saved.size() > 2) {
            round.course = saved[2] as Number;
        }
        if (saved != null && saved.size() > 4) {
            round.locs = saved[3] as Array;
            round.start = saved[4] as Number;
        }
        round.pegColor = defaultPeg();
        return [new RoundView(round), new RoundDelegate(round)];
    }
}

function defaultPeg() as Number {
    return Properties.getValue("pegColor") as Number;
}

function tr(id as ResourceId) as String {
    return WatchUi.loadResource(id) as String;
}

function fmt(id as ResourceId, args as Array) as String {
    return Lang.format(tr(id), args);
}

function myName() as String {
    var n = Properties.getValue("name") as String?;
    return n == null || n.length() == 0 ? tr(Rez.Strings.DefaultName) : n;
}
