import Toybox.Application;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Position;

function serverUrl() as String? {
    var s = Properties.getValue("server") as String?;
    if (s == null || s.length() == 0) {
        return null;
    }
    return s.toCharArray()[s.length() - 1] == '/' ? s.substring(0, s.length() - 1) as String : s;
}

function here() as Array<Double>? {
    var info = Position.getInfo();
    var loc = info.position;
    return loc == null || info.accuracy < Position.QUALITY_POOR ? null : loc.toDegrees();
}

class Uploader {
    private const MAX = 5;
    private var _busy as Boolean = false;

    function initialize() {
    }

    function queue(r as Round, provisional as Boolean) as Void {
        var pegs = [] as Array<Dictionary>;
        for (var i = 0; i < r.hits.size(); i++) {
            var p = {"target" => i + 1, "hit" => r.hits[i], "color" => r.pegs[i]} as Dictionary<String, Number or Double>;
            var loc = i < r.locs.size() ? r.locs[i] as Array<Double>? : null;
            if (loc != null) {
                p["lat"] = loc[0];
                p["lon"] = loc[1];
            }
            pegs.add(p);
        }
        var body = {"start" => r.start, "pegs" => pegs} as Dictionary<String, Object>;
        var d = r.duel;
        if (d != null) {
            body["result"] = d.result(provisional);
            body["outcome"] = d.outcome();
            body["opponent"] = d.oppName;
            body["oppTotal"] = d.oppTotal;
        }
        var box = outbox();
        box.add(body);
        Storage.setValue("outbox", (box.size() > MAX ? box.slice(1, null) : box) as Array<Storage.ValueType>);
    }

    function flush() as Void {
        var server = serverUrl();
        var token = Storage.getValue("token") as String?;
        var box = outbox();
        if (_busy || server == null || token == null || box.size() == 0) {
            return;
        }
        _busy = true;
        Communications.makeWebRequest(server + "/api/rounds", box[0] as Dictionary<Object, Object>, {
            :method => Communications.HTTP_REQUEST_METHOD_POST,
            :headers => {"Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON, "Authorization" => "Bearer " + token},
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        }, method(:onSent));
    }

    function onSent(code as Number, data as Dictionary or String or Null) as Void {
        _busy = false;
        if (code == 200 || code == 400) { // 400 means the server will never take this round
            Storage.setValue("outbox", outbox().slice(1, null) as Array<Storage.ValueType>);
            flush();
        } else if (code == 401) {
            Storage.deleteValue("token");
        }
    }

    function pending() as Number {
        return outbox().size();
    }

    private function outbox() as Array<Dictionary> {
        var box = Storage.getValue("outbox") as Array<Dictionary>?;
        return box == null ? [] as Array<Dictionary> : box;
    }
}

function uploader() as Uploader {
    return (Application.getApp() as ParcoursApp).uploader;
}
