use v6.d;

unit module JavaScript::D3::CodeSnippets3D;

use JavaScript::D3::Utilities;

#============================================================
# ListPlot3D code snippets
#============================================================
my $jsMultiTrajectoryPlotPart = q:to/END/;
function render3DTrajectory(width, height) {

  var host = d3.select(element.get(0));
  host.html("");

  function asNumberTriplet(value, fallback) {
    if (!Array.isArray(value) || value.length !== 3) {
      return fallback.slice();
    }
    var out = [];
    for (var i = 0; i < 3; i++) {
      var n = Number(value[i]);
      out.push(isFinite(n) ? n : fallback[i]);
    }
    return out;
  }

  var boxRatios = asNumberTriplet($BOX_RATIOS, [1, 1, 0.4]).map(function(v) {
    return Math.max(1e-9, Math.abs(v));
  });

  var origin = { x: width / 2, y: height / 2 };
  var showAxes = $AXES;
  var showBoxed = $BOXED;
  var showTicks = $TICKS;
  var zoomingEnabled = $ZOOMING_ENABLED;
  var showLegends = $SHOW_LEGENDS;
  var minScale = 1;
  var maxScale = 1;
  var scale = 1;
  var viewProjection = $VIEW_PROJECTION;
  var perspectiveDistance = 1;
  var viewPoint = asNumberTriplet($VIEW_POINT, [1.3, -2.4, 2.0]);
  var viewVertical = asNumberTriplet($VIEW_VERTICAL, [0, 0, 1]);

  host
    .append("div")
    .style("font-family", "Arial, sans-serif")
    .style("font-size", "$TITLE_FONT_SIZEpx")
    .style("line-height", "1.35")
    .style("margin-bottom", "8px")
    .html($TITLE);

  var svg = host
    .append("svg")
    .attr("width", width)
    .attr("height", height)
    .style("display", "block")
    .style("background", $BACKGROUND_COLOR)
    .style("cursor", "grab");

  var xAxisLabelText = $X_AXIS_LABEL;
  var yAxisLabelText = $Y_AXIS_LABEL;
  var zAxisLabelText = $Z_AXIS_LABEL;
  var xAxisLabelFontSize = $X_AXIS_LABEL_FONT_SIZE;
  var yAxisLabelFontSize = $Y_AXIS_LABEL_FONT_SIZE;
  var zAxisLabelFontSize = $Z_AXIS_LABEL_FONT_SIZE;
  var xAxisLabelFill = $X_AXIS_LABEL_FILL;
  var yAxisLabelFill = $Y_AXIS_LABEL_FILL;
  var zAxisLabelFill = $Z_AXIS_LABEL_FILL;

  // Replace this with your own input array of dicts.
  // Assume all dictionaries within a group share the same `type`.
  var data = $DATA;

  var xMin = Math.min.apply(Math, data.map(function(o) { return o.x; }))
  var xMax = Math.max.apply(Math, data.map(function(o) { return o.x; }))
  var yMin = Math.min.apply(Math, data.map(function(o) { return o.y; }))
  var yMax = Math.max.apply(Math, data.map(function(o) { return o.y; }))
  var zMin = Math.min.apply(Math, data.map(function(o) { return o.z; }))
  var zMax = Math.max.apply(Math, data.map(function(o) { return o.z; }))

  var xMid = 0.5 * (xMin + xMax);
  var yMid = 0.5 * (yMin + yMax);
  var zMid = 0.5 * (zMin + zMax);
  var xHalfSpan = Math.max(1e-9, 0.5 * (xMax - xMin));
  var yHalfSpan = Math.max(1e-9, 0.5 * (yMax - yMin));
  var zHalfSpan = Math.max(1e-9, 0.5 * (zMax - zMin));

  function applyBoxRatios(o) {
    return {
      x: ((o.x - xMid) / xHalfSpan) * 10 * boxRatios[0],
      y: ((o.y - yMid) / yHalfSpan) * 10 * boxRatios[1],
      z: ((o.z - zMid) / zHalfSpan) * 10 * boxRatios[2]
    };
  }

  function mapXValueToScene(v) {
    return ((v - xMid) / xHalfSpan) * 10 * boxRatios[0];
  }

  function mapYValueToScene(v) {
    return ((v - yMid) / yHalfSpan) * 10 * boxRatios[1];
  }

  function mapZValueToScene(v) {
    return ((v - zMid) / zHalfSpan) * 10 * boxRatios[2];
  }

  function dot(a, b) {
    return a.x * b.x + a.y * b.y + a.z * b.z;
  }

  function cross(a, b) {
    return {
      x: a.y * b.z - a.z * b.y,
      y: a.z * b.x - a.x * b.z,
      z: a.x * b.y - a.y * b.x
    };
  }

  function unit(v) {
    var length = Math.sqrt(dot(v, v));
    return length > 1e-9 ? { x: v.x / length, y: v.y / length, z: v.z / length } : { x: 0, y: 0, z: 1 };
  }

  // This is the sole projection path for points, lines, axes, box edges,
  // ticks, and labels. It supports orthographic and perspective projection.
  var cameraForward = unit({ x: viewPoint[0], y: viewPoint[1], z: viewPoint[2] });
  var cameraUpHint = unit({ x: viewVertical[0], y: viewVertical[1], z: viewVertical[2] });

  function cameraBasis() {
    var right = cross(cameraUpHint, cameraForward);
    if (Math.sqrt(dot(right, right)) < 1e-6) {
      right = cross({ x: 0, y: 1, z: 0 }, cameraForward);
    }
    right = unit(right);
    return { right: right, up: unit(cross(cameraForward, right)) };
  }

  function projectScenePoint(point, basis) {
    basis = basis || cameraBasis();
    var x = dot(point, basis.right);
    var y = dot(point, basis.up);
    var depth = dot(point, cameraForward);
    var perspectiveScale = viewProjection === "perspective"
      ? perspectiveDistance / Math.max(1e-9, perspectiveDistance - depth)
      : 1;
    return {
      x: point.x,
      y: point.y,
      z: point.z,
      group: point.group,
      type: point.type,
      rotated: { x: x, y: y, z: depth },
      projected: { x: origin.x + scale * perspectiveScale * x, y: origin.y - scale * perspectiveScale * y },
      depth: depth
    };
  }

  function rotate(vector, axis, angle) {
    var cosine = Math.cos(angle);
    var sine = Math.sin(angle);
    var projection = dot(axis, vector);
    var perpendicular = cross(axis, vector);
    return {
      x: vector.x * cosine + perpendicular.x * sine + axis.x * projection * (1 - cosine),
      y: vector.y * cosine + perpendicular.y * sine + axis.y * projection * (1 - cosine),
      z: vector.z * cosine + perpendicular.z * sine + axis.z * projection * (1 - cosine)
    };
  }

  function makeAxes(ratios) {
    return [
      [{ x: -10 * ratios[0], y: 0, z: 0 }, { x: 10 * ratios[0], y: 0, z: 0 }],
      [{ x: 0, y: -10 * ratios[1], z: 0 }, { x: 0, y: 10 * ratios[1], z: 0 }],
      [{ x: 0, y: 0, z: -10 * ratios[2] }, { x: 0, y: 0, z: 10 * ratios[2] }]
    ];
  }

  function makeBoundingBoxEdges(ratios) {
    var rx = 10 * ratios[0];
    var ry = 10 * ratios[1];
    var rz = 10 * ratios[2];
    var corners = [
      { x: -rx, y: -ry, z: -rz }, // 0
      { x:  rx, y: -ry, z: -rz }, // 1
      { x:  rx, y:  ry, z: -rz }, // 2
      { x: -rx, y:  ry, z: -rz }, // 3
      { x: -rx, y: -ry, z:  rz }, // 4
      { x:  rx, y: -ry, z:  rz }, // 5
      { x:  rx, y:  ry, z:  rz }, // 6
      { x: -rx, y:  ry, z:  rz }  // 7
    ];
    var edgePairs = [
      [0, 1], [1, 2], [2, 3], [3, 0],
      [4, 5], [5, 6], [6, 7], [7, 4],
      [0, 4], [1, 5], [2, 6], [3, 7]
    ];
    return edgePairs.map(function(e) {
      return { a: corners[e[0]], b: corners[e[1]] };
    });
  }

  function makeBoundingBoxAxisLabelAnchors(ratios) {
    var rx = 10 * ratios[0];
    var ry = 10 * ratios[1];
    var rz = 10 * ratios[2];
    var offset = 1.2;
    return [
      {
        text: xAxisLabelText,
        fontSize: xAxisLabelFontSize,
        fill: xAxisLabelFill,
        // Center of x-edge used for box ticks: y = -ry, z = -rz
        p: { x: 0, y: -ry - offset, z: -rz - offset }
      },
      {
        text: yAxisLabelText,
        fontSize: yAxisLabelFontSize,
        fill: yAxisLabelFill,
        // Center of y-edge used for box ticks: x = rx, z = -rz
        p: { x: rx + offset, y: 0, z: -rz - offset }
      },
      {
        text: zAxisLabelText,
        fontSize: zAxisLabelFontSize,
        fill: zAxisLabelFill,
        // Center of z-edge used for box ticks: x = rx, y = -ry
        p: { x: rx + offset, y: -ry - offset, z: 0 }
      }
    ].filter(function(d) { return (d.text || "").length > 0; });
  }

  function makeAxisTicks(ratios) {
    var xValues = d3.ticks(xMin, xMax, 4);
    var yValues = d3.ticks(yMin, yMax, 4);
    var zValues = d3.ticks(zMin, zMax, 4);
    if (!xValues.length) { xValues = [xMin]; }
    if (!yValues.length) { yValues = [yMin]; }
    if (!zValues.length) { zValues = [zMin]; }

    var tickSize = 0.2;
    var labelOffset = 1.1;
    var tickFormat = d3.format(".4~g");
    var segments = [];
    var labels = [];

    for (var i = 0; i < xValues.length; i++) {
      var xValue = xValues[i];
      var x = mapXValueToScene(xValue);
      segments.push({
        a: { x: x, y: -tickSize, z: 0 },
        b: { x: x, y: tickSize, z: 0 }
      });
      labels.push({
        p: { x: x, y: -labelOffset, z: 0 },
        text: tickFormat(xValue)
      });
    }

    for (var j = 0; j < yValues.length; j++) {
      var yValue = yValues[j];
      var y = mapYValueToScene(yValue);
      segments.push({
        a: { x: -tickSize, y: y, z: 0 },
        b: { x: tickSize, y: y, z: 0 }
      });
      labels.push({
        p: { x: labelOffset, y: y, z: 0 },
        text: tickFormat(yValue)
      });
    }

    for (var k = 0; k < zValues.length; k++) {
      var zValue = zValues[k];
      var z = mapZValueToScene(zValue);
      segments.push({
        a: { x: -tickSize, y: 0, z: z },
        b: { x: tickSize, y: 0, z: z }
      });
      labels.push({
        p: { x: labelOffset, y: 0, z: z },
        text: tickFormat(zValue)
      });
    }

    return { segments: segments, labels: labels };
  }

  function makeBoxTicks(ratios) {
    var rx = 10 * ratios[0];
    var ry = 10 * ratios[1];
    var rz = 10 * ratios[2];
    var xValues = d3.ticks(xMin, xMax, 4);
    var yValues = d3.ticks(yMin, yMax, 4);
    var zValues = d3.ticks(zMin, zMax, 4);
    if (!xValues.length) { xValues = [xMin]; }
    if (!yValues.length) { yValues = [yMin]; }
    if (!zValues.length) { zValues = [zMin]; }

    var tickSize = 0.35;
    var labelOffset = 1.1;
    var tickFormat = d3.format(".4~g");
    var segments = [];
    var labels = [];

    // x-axis ticks on bottom-front box edge (y=-ry, z=-rz)
    for (var i = 0; i < xValues.length; i++) {
      var xValue = xValues[i];
      var x = mapXValueToScene(xValue);
      segments.push({
        a: { x: x, y: -ry, z: -rz },
        b: { x: x, y: -ry, z: -rz + tickSize }
      });
      labels.push({
        p: { x: x, y: -ry, z: -rz - labelOffset },
        text: tickFormat(xValue)
      });
    }

    // y-axis ticks on right-front box edge (x=rx, z=-rz)
    for (var j = 0; j < yValues.length; j++) {
      var yValue = yValues[j];
      var y = mapYValueToScene(yValue);
      segments.push({
        a: { x: rx, y: y, z: -rz },
        b: { x: rx, y: y, z: -rz + tickSize }
      });
      labels.push({
        p: { x: rx + labelOffset, y: y, z: -rz },
        text: tickFormat(yValue)
      });
    }

    // z-axis ticks on right-bottom box edge (x=rx, y=-ry)
    for (var k = 0; k < zValues.length; k++) {
      var zValue = zValues[k];
      var z = mapZValueToScene(zValue);
      segments.push({
        a: { x: rx, y: -ry, z: z },
        b: { x: rx, y: -ry + tickSize, z: z }
      });
      labels.push({
        p: { x: rx + labelOffset, y: -ry, z: z },
        text: tickFormat(zValue)
      });
    }

    return { segments: segments, labels: labels };
  }

  var axes = makeAxes(boxRatios);
  var axisTicks = makeAxisTicks(boxRatios);
  var boxTicks = makeBoxTicks(boxRatios);
  var boxEdges = makeBoundingBoxEdges(boxRatios);
  var boxAxisLabelAnchors = makeBoundingBoxAxisLabelAnchors(boxRatios);
  var sceneRadiusSq = 0;

  function includeRadiusPoint(p) {
    var r2 = p.x * p.x + p.y * p.y + p.z * p.z;
    if (r2 > sceneRadiusSq) {
      sceneRadiusSq = r2;
    }
  }

  for (var a = 0; a < axes.length; a++) {
    includeRadiusPoint(axes[a][0]);
    includeRadiusPoint(axes[a][1]);
  }
  for (var be = 0; be < boxEdges.length; be++) {
    includeRadiusPoint(boxEdges[be].a);
    includeRadiusPoint(boxEdges[be].b);
  }

  // Compatibility grouping (avoids d3.group/Array.prototype.flatMap requirements)
  var groupsByName = {};
  var groupOrder = [];
  for (var p = 0; p < data.length; p++) {
    var item = data[p];
    var gname = item.group;
    if (!groupsByName[gname]) {
      groupsByName[gname] = { group: gname, values: [], type: String(item.type || "line").toLowerCase() };
      groupOrder.push(gname);
    }
    var scenePoint = applyBoxRatios(item);
    includeRadiusPoint(scenePoint);
    groupsByName[gname].values.push(scenePoint);
  }

  var sceneRadius = Math.max(1e-9, Math.sqrt(sceneRadiusSq));
  var paddingPx = 24;
  var availableRadiusPx = Math.max(8, 0.5 * Math.min(width, height) - paddingPx);
  perspectiveDistance = 8 * sceneRadius;
  var maximumProjectionScale = viewProjection === "perspective"
    ? perspectiveDistance / (perspectiveDistance - sceneRadius)
    : 1;
  var fitScale = availableRadiusPx / (sceneRadius * maximumProjectionScale);

  // Rotation-safe fit: at this scale (or smaller), all points remain in view.
  maxScale = 20 * fitScale;
  minScale = fitScale * 0.2;
  scale = fitScale;

  var grouped = [];
  for (var gi = 0; gi < groupOrder.length; gi++) {
    grouped.push(groupsByName[groupOrder[gi]]);
  }

  var palette = ( $COLOR_SCHEME || d3.schemeTableau10 || d3.schemeSet2 || d3.schemeCategory10 || [
    "#4e79a7", "#f28e2b", "#e15759", "#76b7b2", "#59a14f",
    "#edc948", "#b07aa1", "#ff9da7", "#9c755f", "#bab0ab"
  ]);
  var color = d3.scaleOrdinal().domain(groupOrder).range(palette);

  var lineGroups = [];
  var pointGroups = [];
  for (var g = 0; g < grouped.length; g++) {
    if (grouped[g].type === "point") {
      pointGroups.push(grouped[g]);
    } else {
      lineGroups.push(grouped[g]);
    }
  }

  var pointData = [];
  for (var pg = 0; pg < pointGroups.length; pg++) {
    for (var pv = 0; pv < pointGroups[pg].values.length; pv++) {
      var pointItem = pointGroups[pg].values[pv];
      pointData.push({
        x: pointItem.x,
        y: pointItem.y,
        z: pointItem.z,
        group: pointGroups[pg].group,
        type: pointGroups[pg].type
      });
    }
  }

  function draw() {
    var basis = cameraBasis();

    if (showAxes) {
      var transformedAxes = axes.map(function(axis) {
        return [projectScenePoint(axis[0], basis), projectScenePoint(axis[1], basis)];
      });

      svg.selectAll("line.axis")
        .data(transformedAxes)
        .join("line")
        .attr("class", "axis")
        .attr("stroke-width", 2)
        .attr("fill", "none")
        .attr("stroke", "#888")
        .attr("x1", function(d) { return d[0].projected.x; })
        .attr("y1", function(d) { return d[0].projected.y; })
        .attr("x2", function(d) { return d[1].projected.x; })
        .attr("y2", function(d) { return d[1].projected.y; });

      if (showTicks) {
        var axisLabels = [
          {
            text: xAxisLabelText,
            x: transformedAxes[0][1].projected.x,
            y: transformedAxes[0][1].projected.y,
            fontSize: xAxisLabelFontSize,
            fill: xAxisLabelFill
          },
          {
            text: yAxisLabelText,
            x: transformedAxes[1][1].projected.x,
            y: transformedAxes[1][1].projected.y,
            fontSize: yAxisLabelFontSize,
            fill: yAxisLabelFill
          },
          {
            text: zAxisLabelText,
            x: transformedAxes[2][1].projected.x,
            y: transformedAxes[2][1].projected.y,
            fontSize: zAxisLabelFontSize,
            fill: zAxisLabelFill
          }
        ].filter(function(d) { return (d.text || "").length > 0; });

        svg.selectAll("text.axis-label")
          .data(axisLabels)
          .join("text")
          .attr("class", "axis-label")
          .attr("x", function(d) { return d.x + 8; })
          .attr("y", function(d) { return d.y - 8; })
          .style("font-size", function(d) { return d.fontSize.toString() + "px"; })
          .style("fill", function(d) { return d.fill; })
          .text(function(d) { return d.text; });

        var projectedTickSegments = axisTicks.segments.map(function(s) {
          return {
            a: projectScenePoint(s.a, basis).projected,
            b: projectScenePoint(s.b, basis).projected
          };
        });

        svg.selectAll("line.axis-tick")
          .data(projectedTickSegments)
          .join("line")
          .attr("class", "axis-tick")
          .attr("stroke-width", 1)
          .attr("stroke", "#777")
          .attr("x1", function(d) { return d.a.x; })
          .attr("y1", function(d) { return d.a.y; })
          .attr("x2", function(d) { return d.b.x; })
          .attr("y2", function(d) { return d.b.y; });

        var projectedTickLabels = axisTicks.labels.map(function(l) {
          return {
            text: l.text,
            projected: projectScenePoint(l.p, basis).projected
          };
        });

        svg.selectAll("text.axis-tick-label")
          .data(projectedTickLabels)
          .join("text")
          .attr("class", "axis-tick-label")
          .attr("font-size", 10)
          .attr("fill", "#777")
          .attr("x", function(d) { return d.projected.x; })
          .attr("y", function(d) { return d.projected.y; })
          .attr("text-anchor", "middle")
          .text(function(d) { return d.text; });
      } else {
        svg.selectAll("text.axis-label").remove();
        svg.selectAll("line.axis-tick").remove();
        svg.selectAll("text.axis-tick-label").remove();
      }
    } else {
      svg.selectAll("line.axis").remove();
      svg.selectAll("text.axis-label").remove();
      svg.selectAll("line.axis-tick").remove();
      svg.selectAll("text.axis-tick-label").remove();
    }

    if (showBoxed) {
      var projectedBoxEdges = boxEdges.map(function(e) {
        return {
          a: projectScenePoint(e.a, basis).projected,
          b: projectScenePoint(e.b, basis).projected
        };
      });

      svg.selectAll("line.bounding-box")
        .data(projectedBoxEdges)
        .join("line")
        .attr("class", "bounding-box")
        .attr("stroke-width", 1)
        .attr("stroke", "#999")
        .attr("fill", "none")
        .attr("x1", function(d) { return d.a.x; })
        .attr("y1", function(d) { return d.a.y; })
        .attr("x2", function(d) { return d.b.x; })
        .attr("y2", function(d) { return d.b.y; });

      var projectedBoxAxisLabels = boxAxisLabelAnchors.map(function(a) {
        return {
          text: a.text,
          fontSize: a.fontSize,
          fill: a.fill,
          projected: projectScenePoint(a.p, basis).projected
        };
      });

      svg.selectAll("text.box-axis-label")
        .data(projectedBoxAxisLabels)
        .join("text")
        .attr("class", "box-axis-label")
        .style("font-size", function(d) { return d.fontSize + "px"; })
        .style("fill", function(d) { return d.fill; })
        .attr("x", function(d) { return d.projected.x; })
        .attr("y", function(d) { return d.projected.y; })
        .attr("text-anchor", "middle")
        .text(function(d) { return d.text; });

      if (showTicks) {
        var projectedBoxTickSegments = boxTicks.segments.map(function(s) {
          return {
            a: projectScenePoint(s.a, basis).projected,
            b: projectScenePoint(s.b, basis).projected
          };
        });

        svg.selectAll("line.box-tick")
          .data(projectedBoxTickSegments)
          .join("line")
          .attr("class", "box-tick")
          .attr("stroke-width", 1)
          .attr("stroke", "#777")
          .attr("x1", function(d) { return d.a.x; })
          .attr("y1", function(d) { return d.a.y; })
          .attr("x2", function(d) { return d.b.x; })
          .attr("y2", function(d) { return d.b.y; });

        var projectedBoxTickLabels = boxTicks.labels.map(function(l) {
          return {
            text: l.text,
            projected: projectScenePoint(l.p, basis).projected
          };
        });

        svg.selectAll("text.box-tick-label")
          .data(projectedBoxTickLabels)
          .join("text")
          .attr("class", "box-tick-label")
          .attr("font-size", 10)
          .attr("fill", "#777")
          .attr("x", function(d) { return d.projected.x; })
          .attr("y", function(d) { return d.projected.y; })
          .attr("text-anchor", "middle")
          .text(function(d) { return d.text; });
      } else {
        svg.selectAll("line.box-tick").remove();
        svg.selectAll("text.box-tick-label").remove();
      }
    } else {
      svg.selectAll("line.bounding-box").remove();
      svg.selectAll("text.box-axis-label").remove();
      svg.selectAll("line.box-tick").remove();
      svg.selectAll("text.box-tick-label").remove();
    }

    var lineRenderData = lineGroups.map(function(group) {
      return {
        group: group.group,
        projected: group.values.map(function(point) { return projectScenePoint(point, basis).projected; })
      };
    });

    svg.selectAll("path.trajectory")
      .data(lineRenderData)
      .join("path")
      .attr("class", "trajectory")
      .attr("fill", "none")
      .attr("stroke", function(d) { return color(d.group); })
      .attr("stroke-width", $STROKE_WIDTH)
      .attr("stroke-linejoin", "round")
      .attr("stroke-linecap", "round")
      .attr("d", function(d) {
        return d.projected.map(function(point, index) {
          return (index ? "L" : "M") + point.x + "," + point.y;
        }).join("");
      });

    var transformedPoints = pointData.map(function(point) { return projectScenePoint(point, basis); })
      .sort(function(a, b) { return d3.ascending(a.depth, b.depth); });

    svg.selectAll("circle.point")
      .data(transformedPoints)
      .join("circle")
      .attr("class", "point")
      .attr("fill", function(d) { return color(d.group); })
      .attr("stroke", "black")
      .attr("stroke-width", $POINT_RADIUS)
      .attr("cx", function(d) { return d.projected.x; })
      .attr("cy", function(d) { return d.projected.y; })
      .attr("r", function(d) { return Math.max($POINT_RADIUS, 2 * $POINT_RADIUS - 0.2 + 0.02 * d.rotated.z); });

    if (showLegends) {
      svg.selectAll("text.legend")
        .data(grouped)
        .join("text")
        .attr("class", "legend")
        .attr("x", 12)
        .attr("y", function(d, i) { return 20 + i * 18; })
        .attr("font-size", 12)
        .attr("fill", function(d) { return color(d.group); })
        .text(function(d) { return (d.legend || d.group || ""); });
    } else {
      svg.selectAll("text.legend").remove();
    }
  }

  draw();

  var startX = 0;
  var startY = 0;
  var startForward = cameraForward;
  var startBasis = cameraBasis();

  svg.call(
    d3.drag()
      .on("start", function(event) {
        svg.style("cursor", "grabbing");
        startX = event.x;
        startY = event.y;
        startForward = cameraForward;
        startBasis = cameraBasis();
      })
      .on("drag", function(event) {
        var dx = event.x - startX;
        var dy = event.y - startY;
        // Horizontal drag yaws; vertical drag pitches. The camera-basis
        // approach has no Euler-angle reset or roll ambiguity.
        cameraForward = unit(rotate(
          rotate(startForward, cameraUpHint, dx * 0.01),
          startBasis.right,
          -dy * 0.01
        ));
        draw();
      })
      .on("end", function() {
        svg.style("cursor", "grab");
      })
  );

  if (zoomingEnabled) {
    svg.on("wheel", function(event) {
      event.preventDefault();
      var factor = event.deltaY > 0 ? 0.92 : 1.08;
      scale = Math.max(minScale, Math.min(maxScale, scale * factor));
      draw();
    });
  } else {
    svg.on("wheel", null);
  }
}
render3DTrajectory($WIDTH, $HEIGHT);
END

#============================================================
# ListPlot3D code snippets accessors
#============================================================

our sub GetMultiTrajectoryPlotPart() {
    return $jsMultiTrajectoryPlotPart;
}

#============================================================
# SurfacePlot3D code snippets
#============================================================
my $jsSurfacePlotPart = q:to/END/;
(function() {
  if (!d3.Delaunay) {
    d3.select(element.get(0)).append("div")
      .style("color", "#b00020")
      .text("This D3 build does not provide Delaunay triangulation.");
    return;
  }

  var host = d3.select(element.get(0));
  host.html("");
  var width = $WIDTH, height = $HEIGHT;
  var margin = $MARGINS;
  var surfaces = $DATA;
  var boxRatios = $BOX_RATIOS;
  var viewPoint = $VIEW_POINT;
  var viewVertical = $VIEW_VERTICAL;
  var viewProjection = $VIEW_PROJECTION;
  var scale = $SCALE, initialScale = scale;
  var zoomingEnabled = $ZOOMING_ENABLED, showAxes = $AXES, showBoxed = $BOXED, showTicks = $TICKS;
  var origin = { x: width / 2, y: height / 2 };
  var palette = $COLOR_SCHEME;
  var color = d3.scaleOrdinal().domain(surfaces.map(function(s) { return s.group; })).range(palette);

  if ($TITLE) {
    host.append("div").style("font", "$TITLE_FONT_SIZEpx sans-serif")
      .style("color", $TITLE_COLOR).style("margin-bottom", "6px").text($TITLE);
  }
  var svg = host.append("svg").attr("width", width).attr("height", height)
    .style("display", "block").style("background", $BACKGROUND).style("cursor", "grab");

  function dot(a, b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
  function cross(a, b) { return { x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x }; }
  function unit(v) {
    var n = Math.sqrt(dot(v, v));
    return n > 1e-9 ? { x: v.x / n, y: v.y / n, z: v.z / n } : { x: 0, y: 0, z: 1 };
  }
  function sceneBounds() {
    var all = [];
    surfaces.forEach(function(s) { all = all.concat(s.points); });
    return {
      x0: d3.min(all, function(p) { return p.x; }), x1: d3.max(all, function(p) { return p.x; }),
      y0: d3.min(all, function(p) { return p.y; }), y1: d3.max(all, function(p) { return p.y; }),
      z0: d3.min(all, function(p) { return p.z; }), z1: d3.max(all, function(p) { return p.z; })
    };
  }
  var bounds = sceneBounds();
  function map(value, lo, hi, ratio) {
    var mid = (lo + hi) / 2, half = Math.max(1e-9, (hi - lo) / 2);
    return (value - mid) / half * 10 * ratio;
  }
  surfaces.forEach(function(surface) {
    surface.scenePoints = surface.points.map(function(p) {
      return { x: map(p.x, bounds.x0, bounds.x1, boxRatios[0]),
               y: map(p.y, bounds.y0, bounds.y1, boxRatios[1]),
               z: map(p.z, bounds.z0, bounds.z1, boxRatios[2]) };
    });
    surface.faces = [];
    if (surface.regular) {
      for (var row = 0; row < surface.rows - 1; row++) {
        for (var column = 0; column < surface.columns - 1; column++) {
          var index = row * surface.columns + column;
          surface.faces.push([surface.scenePoints[index], surface.scenePoints[index + 1], surface.scenePoints[index + surface.columns + 1], surface.scenePoints[index + surface.columns]]);
        }
      }
    } else {
      var triangulation = d3.Delaunay.from(surface.scenePoints, function(p) { return p.x; }, function(p) { return p.y; });
      for (var i = 0; i < triangulation.triangles.length; i += 3) {
        surface.faces.push([
          surface.scenePoints[triangulation.triangles[i]],
          surface.scenePoints[triangulation.triangles[i + 1]],
          surface.scenePoints[triangulation.triangles[i + 2]]
        ]);
      }
    }
  });

  var sceneRadiusSq = 0;
  surfaces.forEach(function(surface) {
    surface.scenePoints.forEach(function(point) {
      sceneRadiusSq = Math.max(sceneRadiusSq, dot(point, point));
    });
  });
  sceneRadiusSq = Math.max(sceneRadiusSq,
    100 * (boxRatios[0] * boxRatios[0] + boxRatios[1] * boxRatios[1] + boxRatios[2] * boxRatios[2]));
  var perspectiveDistance = 8 * Math.max(1e-9, Math.sqrt(sceneRadiusSq));

  // Camera basis: view-point looks from the center toward the viewer, while
  // view-vertical selects the direction that remains up on screen.
  var cameraForward = unit({ x: viewPoint[0], y: viewPoint[1], z: viewPoint[2] });
  var cameraUpHint = unit({ x: viewVertical[0], y: viewVertical[1], z: viewVertical[2] });
  function cameraBasis() {
    var right = cross(cameraUpHint, cameraForward);
    if (Math.sqrt(dot(right, right)) < 1e-6) { right = cross({ x: 0, y: 1, z: 0 }, cameraForward); }
    right = unit(right);
    return { right: right, up: unit(cross(cameraForward, right)) };
  }
  function project(p) {
    var basis = cameraBasis();
    var depth = dot(p, cameraForward);
    var perspectiveScale = viewProjection === "perspective"
      ? perspectiveDistance / Math.max(1e-9, perspectiveDistance - depth)
      : 1;
    return {
      x: origin.x + scale * perspectiveScale * dot(p, basis.right),
      y: origin.y - scale * perspectiveScale * dot(p, basis.up),
      depth: depth
    };
  }
  function path(face) {
    return face.map(function(p, i) { var q = project(p); return (i ? "L" : "M") + q.x + "," + q.y; }).join("") + "Z";
  }
  function rotate(v, axis, angle) {
    var c = Math.cos(angle), s = Math.sin(angle), d = dot(axis, v), q = cross(axis, v);
    return { x: v.x * c + q.x * s + axis.x * d * (1 - c), y: v.y * c + q.y * s + axis.y * d * (1 - c), z: v.z * c + q.z * s + axis.z * d * (1 - c) };
  }
  function boxEdges() {
    var x = 10 * boxRatios[0], y = 10 * boxRatios[1], z = 10 * boxRatios[2];
    var c = [{x:-x,y:-y,z:-z},{x:x,y:-y,z:-z},{x:x,y:y,z:-z},{x:-x,y:y,z:-z},{x:-x,y:-y,z:z},{x:x,y:-y,z:z},{x:x,y:y,z:z},{x:-x,y:y,z:z}];
    return [[0,1],[1,2],[2,3],[3,0],[4,5],[5,6],[6,7],[7,4],[0,4],[1,5],[2,6],[3,7]].map(function(e) { return [c[e[0]], c[e[1]]]; });
  }
  function sceneAxes() {
    var x = 10 * boxRatios[0], y = 10 * boxRatios[1], z = 10 * boxRatios[2];
    return [[{x:-x,y:0,z:0},{x:x,y:0,z:0}],[{x:0,y:-y,z:0},{x:0,y:y,z:0}],[{x:0,y:0,z:-z},{x:0,y:0,z:z}]];
  }
  function scaleX(value) { return map(value, bounds.x0, bounds.x1, boxRatios[0]); }
  function scaleY(value) { return map(value, bounds.y0, bounds.y1, boxRatios[1]); }
  function scaleZ(value) { return map(value, bounds.z0, bounds.z1, boxRatios[2]); }
  function makeTicks(boxed) {
    var xValues = d3.ticks(bounds.x0, bounds.x1, 4);
    var yValues = d3.ticks(bounds.y0, bounds.y1, 4);
    var zValues = d3.ticks(bounds.z0, bounds.z1, 4);
    var format = d3.format(".4~g"), size = boxed ? 0.35 : 0.2, offset = 0.9;
    var rx = 10 * boxRatios[0], ry = 10 * boxRatios[1], rz = 10 * boxRatios[2];
    var lines = [], labels = [];
    xValues.forEach(function(value) {
      var x = scaleX(value), y = boxed ? -ry : 0, z = boxed ? -rz : 0;
      lines.push([{x:x,y:y,z:z},{x:x,y:y,z:z + size}]);
      labels.push({p:{x:x,y:y,z:z - offset}, text:format(value)});
    });
    yValues.forEach(function(value) {
      var x = boxed ? rx : 0, y = scaleY(value), z = boxed ? -rz : 0;
      lines.push([{x:x,y:y,z:z},{x:x,y:y,z:z + size}]);
      labels.push({p:{x:x + offset,y:y,z:z}, text:format(value)});
    });
    zValues.forEach(function(value) {
      var x = boxed ? rx : 0, y = boxed ? -ry : 0, z = scaleZ(value);
      lines.push([{x:x,y:y,z:z},{x:x,y:y + size,z:z}]);
      labels.push({p:{x:x + offset,y:y,z:z}, text:format(value)});
    });
    return { lines: lines, labels: labels };
  }
  function drawLines(selector, lines, stroke, width) {
    var className = selector.split(".")[1];
    svg.selectAll(selector).data(lines).join("line").attr("class", className)
      .attr("stroke", stroke).attr("stroke-width", width)
      .attr("x1", function(d) { return project(d[0]).x; }).attr("y1", function(d) { return project(d[0]).y; })
      .attr("x2", function(d) { return project(d[1]).x; }).attr("y2", function(d) { return project(d[1]).y; });
  }

  function draw() {
    var faces = [];
    surfaces.forEach(function(surface) {
      surface.faces.forEach(function(face) {
        faces.push({ face: face, group: surface.group });
      });
    });
    // SVG has no depth buffer; this is the painter's ordering for all surfaces.
    faces.sort(function(a, b) { return d3.ascending(d3.mean(a.face, function(p) { return project(p).depth; }), d3.mean(b.face, function(p) { return project(p).depth; })); });

    svg.selectAll("path.surface-face")
      .data(faces)
      .join("path")
      .attr("class", "surface-face")
      .attr("d", function(d) { return path(d.face); })
      .attr("fill", function(d) { return color(d.group); })
      .attr("fill-opacity", $OPACITY)
      .attr("stroke", $WIREFRAME ? function(d) { return color(d.group); } : "none")
      .attr("stroke-width", $STROKE_WIDTH);

    if (showAxes) { drawLines("line.surface-axis", sceneAxes(), "#777", 1.5); }
    else { svg.selectAll("line.surface-axis").remove(); }
    if (showBoxed) { drawLines("line.surface-box", boxEdges(), "#999", 1); }
    else { svg.selectAll("line.surface-box").remove(); }
    if (showTicks && (showAxes || showBoxed)) {
      var ticks = makeTicks(showBoxed);
      drawLines("line.surface-tick", ticks.lines, "#777", 1);
      svg.selectAll("text.surface-tick-label").data(ticks.labels).join("text")
        .attr("class", "surface-tick-label").attr("font-size", 10).attr("fill", "#666")
        .attr("x", function(d) { return project(d.p).x; }).attr("y", function(d) { return project(d.p).y; })
        .attr("text-anchor", "middle").text(function(d) { return d.text; });
    } else {
      svg.selectAll("line.surface-tick").remove();
      svg.selectAll("text.surface-tick-label").remove();
    }

    if ($SHOW_LEGENDS) {
      svg.selectAll("g.surface-legend").data(surfaces).join("g")
        .attr("class", "surface-legend")
        .attr("transform", function(d, i) { return "translate(" + (width - margin.right + 8) + "," + (18 + i * 18) + ")"; })
        .each(function(d) {
          var item = d3.select(this);
          item.selectAll("rect").data([d]).join("rect").attr("width", 10).attr("height", 10).attr("fill", color(d.group));
          item.selectAll("text").data([d]).join("text").attr("x", 14).attr("y", 9).attr("font-size", 12).attr("fill", $TITLE_COLOR).text(d.group);
        });
    } else {
      svg.selectAll("g.surface-legend").remove();
    }
  }

  draw();
  var startX, startY, startForward;
  svg.call(d3.drag()
    .on("start", function(event) { svg.style("cursor", "grabbing"); startX = event.x; startY = event.y; startForward = cameraForward; })
    .on("drag", function(event) {
      var basis = cameraBasis();
      cameraForward = unit(rotate(rotate(startForward, cameraUpHint, (event.x - startX) * 0.01), basis.right, -(event.y - startY) * 0.01));
      draw();
    })
    .on("end", function() { svg.style("cursor", "grab"); }));
  if (zoomingEnabled) {
    svg.on("wheel", function(event) { event.preventDefault(); scale = Math.max(initialScale * 0.2, Math.min(initialScale * 4, scale * (event.deltaY > 0 ? 0.92 : 1.08))); draw(); });
  }
})();
END

our sub GetSurfacePlotPart() {
    return $jsSurfacePlotPart;
}
