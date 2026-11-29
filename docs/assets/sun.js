// Light between sunrise and sunset in Edinburgh, dark otherwise. @edtiss
window.edSun = (function () {
  function times(date) {                       // standard sunrise equation, good to a few minutes
    var rad = Math.PI / 180, lat = 55.953, lon = -3.188;
    var n = Math.round(date.getTime() / 86400000 + 2440587.5 - 2451545.0 + lon / 360);
    var J = n - lon / 360, M = (357.5291 + 0.98560028 * J) % 360;
    var C = 1.9148 * Math.sin(M * rad) + 0.02 * Math.sin(2 * M * rad) + 0.0003 * Math.sin(3 * M * rad);
    var L = (M + C + 282.9372) % 360;
    var noon = 2451545.0 + J + 0.0053 * Math.sin(M * rad) - 0.0069 * Math.sin(2 * L * rad);
    var dec = Math.asin(Math.sin(L * rad) * Math.sin(23.4397 * rad));
    var h = Math.acos((Math.sin(-0.833 * rad) - Math.sin(lat * rad) * Math.sin(dec)) / (Math.cos(lat * rad) * Math.cos(dec))) / rad / 360;
    var ms = function (j) { return (j - 2440587.5) * 86400000; };
    return { rise: ms(noon - h), set: ms(noon + h) };
  }
  return {
    times: times,
    isNight: function (d) { d = d || new Date(); var t = times(d); return d.getTime() < t.rise || d.getTime() > t.set; }
  };
})();
