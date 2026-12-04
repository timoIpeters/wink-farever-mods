package modperf;

#if farever_perf
/** Development builds only. Measure elapsed game-thread work; emit one summary per active window. */
class WorkSample {
    final label:String;
    var first=-1.;
    var calls=0;
    var units=0.;
    var total=0.;
    var peak=0.;
    public function new(label:String) this.label=label;
    public function end(start:Float,work:Int):Void {
        var now=haxe.Timer.stamp(), ms=(now-start)*1000;
        if(first<0)first=start;
        calls++;units+=work;total+=ms;if(ms>peak)peak=ms;
        if(now-first<30)return;
        trace('[Farever perf] '+label+': '+calls+' calls, '+units+' units, '+round(total)+' ms total, '+round(peak)+' ms max over '+round(now-first)+' s');
        first=-1;calls=0;units=total=peak=0;
    }
    static inline function round(v:Float):Float return Math.round(v*100)/100;
}
#end
