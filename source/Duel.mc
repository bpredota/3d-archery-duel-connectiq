import Toybox.Ant;
import Toybox.Lang;
import Toybox.StringUtil;
import Toybox.Time;

module Msg {
    const STATUS = 1;
    const NAME1 = 2;
    const NAME2 = 3;
    const FINAL = 4;
    const CONFIRM = 5;
}

class Duel {
    var id as Number;
    var code as Number;
    var myName as String;
    var oppName as String = tr(Rez.Strings.Opponent);
    var oppTargets as Number = -1;
    var oppTotal as Number = 0;
    var oppSeen as Number = 0;
    var oppFinal as Array<Number>? = null;
    var confirmed as Boolean = false;
    var finished as Boolean = false;
    private var _round as Round;
    private var _seq as Number = 0;
    private var _nameBytes as Array<Number>;
    private var _oppNameBytes as Array<Number> = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0] as Array<Number>;

    function initialize(round as Round, id_ as Number, code_ as Number, name as String) {
        _round = round;
        id = id_;
        code = code_;
        myName = name;
        _nameBytes = name.toUtf8Array().slice(0, 12);
        while (_nameBytes.size() < 12) {
            _nameBytes.add(0);
        }
    }

    function next() as Array<Number> {
        _seq = (_seq + 1) % 256;
        var r = _round;
        if (_seq % 4 == 3) {
            var part = (_seq / 4) % 2;
            return [Msg.NAME1 + part, id].addAll(_nameBytes.slice(part * 6, part * 6 + 6)) as Array<Number>;
        }
        if (!finished) {
            return pack(Msg.STATUS, r.hits.size(), r.total(), last());
        }
        var f = oppFinal;
        if (f != null && _seq % 2 == 0) {
            return pack(Msg.CONFIRM, f[0], f[1], 0);
        }
        return pack(Msg.FINAL, r.hits.size(), r.total(), last());
    }

    function receive(p as Array<Number>, now as Number) as Boolean {
        if (p.size() < 8 || p[1] == id || p[0] < Msg.STATUS || p[0] > Msg.CONFIRM) {
            return false;
        }
        oppSeen = now;
        var t = p[0];
        var total = p[3] + p[4] * 256;
        if (t == Msg.NAME1 || t == Msg.NAME2) {
            for (var i = 0; i < 6; i++) {
                _oppNameBytes[(t - Msg.NAME1) * 6 + i] = p[2 + i];
            }
            var end = _oppNameBytes.indexOf(0);
            var name = StringUtil.utf8ArrayToString(_oppNameBytes.slice(0, end < 0 ? 12 : end));
            oppName = name.equals(myName) ? name + " (2)" : name;
        } else if (t == Msg.CONFIRM) {
            confirmed = finished && p[2] == _round.hits.size() && total == _round.total();
        } else {
            oppTargets = p[2];
            oppTotal = total;
            if (t == Msg.FINAL) {
                oppFinal = [p[2], total] as Array<Number>;
            }
        }
        return true;
    }

    function done() as Boolean {
        return finished && confirmed && oppFinal != null;
    }

    function outcome() as Number {
        var a = _round.total();
        return a > oppTotal ? 1 : a < oppTotal ? 2 : 3;
    }

    function result(provisional as Boolean) as String {
        var s = fmt([Rez.Strings.ResultWin, Rez.Strings.ResultLoss, Rez.Strings.ResultTie][outcome() - 1], [_round.total() + ":" + oppTotal, oppName]);
        return provisional ? fmt(Rez.Strings.ResultProv, [s]) : s;
    }

    private function last() as Number {
        var n = _round.hits.size();
        return n == 0 ? 0 : Scoring.POINTS[_round.hits[n - 1]];
    }

    private function pack(type as Number, targets as Number, total as Number, last as Number) as Array<Number> {
        return [type, id, targets, total % 256, total / 256, last, _seq, 0] as Array<Number>;
    }
}

class AntLink extends Ant.GenericChannel {
    private var _duel as Duel;
    private var _onChange as Method() as Void;

    function initialize(duel as Duel, onChange as Method() as Void) {
        _duel = duel;
        _onChange = onChange;
        GenericChannel.initialize(method(:onMessage), new Ant.ChannelAssignment(
            duel.id == 0 ? Ant.CHANNEL_TYPE_TX_NOT_RX : Ant.CHANNEL_TYPE_RX_NOT_TX, Ant.NETWORK_PUBLIC));
        GenericChannel.setDeviceConfig(new Ant.DeviceConfig({
            :deviceNumber => duel.code,
            :deviceType => 77,
            :transmissionType => 1,
            :messagePeriod => 16384,
            :radioFrequency => 20 + duel.code % 30, // 2420-2449 MHz, away from ANT+ 2457
            :searchTimeoutLowPriority => 10
        }));
        GenericChannel.open();
        send();
    }

    function onMessage(msg as Ant.Message) as Void {
        var p = msg.getPayload();
        if (msg.messageId == Ant.MSG_ID_BROADCAST_DATA || msg.messageId == Ant.MSG_ID_ACKNOWLEDGED_DATA) {
            if (_duel.receive(p, Time.now().value())) {
                _onChange.invoke();
            }
            if (_duel.id == 1) {
                send();
            }
        } else if (msg.messageId == Ant.MSG_ID_CHANNEL_RESPONSE_EVENT && p[0] == Ant.MSG_ID_RF_EVENT) {
            if (p[1] == Ant.MSG_CODE_EVENT_TX) {
                send();
            } else if (p[1] == Ant.MSG_CODE_EVENT_CHANNEL_CLOSED) {
                GenericChannel.open();
            }
        }
    }

    private function send() as Void {
        var m = new Ant.Message();
        m.setPayload(_duel.next());
        GenericChannel.sendBroadcast(m);
    }
}
