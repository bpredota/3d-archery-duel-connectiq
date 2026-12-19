import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.FitContributor;
import Toybox.Lang;

class Recorder {
    var session as ActivityRecording.Session?;
    private var _lap as Array<FitContributor.Field> = [] as Array<FitContributor.Field>;
    private var _summary as Array<FitContributor.Field> = [] as Array<FitContributor.Field>;
    private var _cumulative as FitContributor.Field?;
    private var _oppLap as FitContributor.Field?;
    private var _result as FitContributor.Field?;
    private var _oppTotal as FitContributor.Field?;
    private var _outcome as FitContributor.Field?;

    function start(r as Round) as Void {
        var s = ActivityRecording.createSession({:name => "3D Archery", :sport => 79 as Activity.Sport}); // FIT sport 79 = archery, no SDK constant
        var u8 = FitContributor.DATA_TYPE_UINT8;
        var u16 = FitContributor.DATA_TYPE_UINT16;
        var f = FitContributor.DATA_TYPE_FLOAT;
        var lap = {:mesgType => FitContributor.MESG_TYPE_LAP};
        var ses = {:mesgType => FitContributor.MESG_TYPE_SESSION};
        _lap = [
            s.createField("target", 0, u8, lap),
            s.createField("points", 1, u8, lap),
            s.createField("hit", 2, u8, lap),
            s.createField("peg", 3, u8, lap),
            s.createField("sum", 4, u16, lap)
        ];
        _summary = [
            s.createField("total", 6, u16, ses),
            s.createField("avg", 7, f, ses),
            s.createField("kill_rate", 8, f, ses),
            s.createField("first_rate", 9, f, ses),
            s.createField("misses", 10, u8, ses),
            s.createField("targets", 11, u8, ses)
        ];
        _cumulative = s.createField("cumulative", 14, u16, {:mesgType => FitContributor.MESG_TYPE_RECORD});
        if (r.duel != null) {
            _oppLap = s.createField("opp_sum", 5, u16, lap);
            _result = s.createField("result", 12, FitContributor.DATA_TYPE_STRING, {:mesgType => FitContributor.MESG_TYPE_SESSION, :count => 64});
            _oppTotal = s.createField("opp_total", 13, u16, ses);
            _outcome = s.createField("outcome", 15, u8, ses);
        }
        s.start();
        session = s;
    }

    function setTotal(total as Number) as Void {
        if (_cumulative != null) {
            _cumulative.setData(total);
        }
    }

    function closeLap(r as Round, i as Number) as Void {
        writeLap(r, i);
        (session as ActivityRecording.Session).addLap();
    }

    function finish(r as Round, provisional as Boolean) as Void {
        var s = session as ActivityRecording.Session;
        var n = r.hits.size();
        writeLap(r, n - 1);
        var v = [r.total(), r.avg(), r.rate(Scoring.KILL), r.rate(Scoring.FIRST), r.count(Scoring.MISS), n];
        for (var k = 0; k < v.size(); k++) {
            _summary[k].setData(v[k]);
        }
        var d = r.duel;
        var result = _result;
        var oppTotal = _oppTotal;
        var outcome = _outcome;
        if (d != null && result != null && oppTotal != null && outcome != null) {
            result.setData(d.result(provisional));
            oppTotal.setData(d.oppTotal);
            outcome.setData(d.outcome());
        }
        s.stop();
        s.save();
        session = null;
    }

    function discard() as Void {
        if (session != null) {
            session.stop();
            session.discard();
            session = null;
        }
    }

    private function writeLap(r as Round, i as Number) as Void {
        var v = [i + 1, Scoring.POINTS[r.hits[i]], r.hits[i], r.pegs[i], r.sumTo(i + 1)];
        for (var k = 0; k < v.size(); k++) {
            _lap[k].setData(v[k]);
        }
        var d = r.duel;
        var oppLap = _oppLap;
        if (d != null && oppLap != null) {
            oppLap.setData(d.oppTotal);
        }
    }
}
