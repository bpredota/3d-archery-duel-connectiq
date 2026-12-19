import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Timer;
import Toybox.WatchUi;

class PairView extends WatchUi.View {
    private var _code as String = "";
    private var _text as String;
    private var _id as String? = null;
    private var _timer as Timer.Timer = new Timer.Timer();

    function initialize() {
        View.initialize();
        _text = tr(Rez.Strings.Connecting);
    }

    function onShow() as Void {
        if (_id == null) {
            start();
        }
    }

    function onHide() as Void {
        _timer.stop();
    }

    function onUpdate(dc as Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var center = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
        if (_code.length() > 0) {
            dc.drawText(w / 2, h * 40 / 100, Graphics.FONT_NUMBER_MEDIUM, _code, center);
        }
        var text = Graphics.fitTextToArea(_text, Graphics.FONT_XTINY, w * 70 / 100, h * 30 / 100, true);
        dc.drawText(w / 2, _code.length() > 0 ? h * 70 / 100 : h / 2, Graphics.FONT_XTINY, text, center);
    }

    private function start() as Void {
        var server = serverUrl();
        if (server == null) {
            show("", tr(Rez.Strings.NoServer));
            return;
        }
        Communications.makeWebRequest(server + "/api/pair", {}, {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {"Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onPair));
    }

    function onPair(code as Number, data as Dictionary or String or Null) as Void {
        if (code != 200 || !(data instanceof Dictionary)) {
            show("", fmt(Rez.Strings.NetError, [code]));
            return;
        }
        _id = data["id"] as String;
        show(data["code"] as String, tr(Rez.Strings.PairHint));
        _timer.start(method(:poll), 3000, true);
    }

    function poll() as Void {
        Communications.makeWebRequest(serverUrl() + "/api/pair/" + _id, null, {
            :method => Communications.HTTP_REQUEST_METHOD_GET,
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onPoll));
    }

    function onPoll(code as Number, data as Dictionary or String or Null) as Void {
        if (code == 200 && data instanceof Dictionary && data["token"] != null) {
            _timer.stop();
            Storage.setValue("token", data["token"] as String);
            show("", tr(Rez.Strings.Connected));
            uploader().flush();
        } else if (code == 404) {
            _timer.stop();
            _id = null;
            start();
        }
    }

    private function show(code as String, text as String) as Void {
        _code = code;
        _text = text;
        WatchUi.requestUpdate();
    }
}
