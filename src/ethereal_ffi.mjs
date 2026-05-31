export function renderRectangle(ctx, x, y, width, height) {
	ctx.fillRect(x, y, width, height);
}

export function renderPolygon(ctx, points) {
	ctx.beginPath();
	ctx.moveTo(points[0][0], points[0][1]);
	for (const point of points.slice(1)) {
		ctx.lineTo(point[0], point[1]);
	}
	ctx.closePath();
	ctx.fill();
}

export function setFill(ctx, style) {
	ctx.fillStyle = style;
}

export function resetFill(ctx) {
	ctx.fillStyle = undefined;
}

export function setRotation(ctx, angle, anchor_point) {
	ctx.save();
	ctx.translate(anchor_point[0], anchor_point[1]);
	ctx.rotate((angle * Math.PI) / 180);
	ctx.translate(-anchor_point[0], -anchor_point[1]);
}

export function setTranslation(ctx, translation) {
	ctx.save();
	ctx.translate(translation[0], translation[1]);
}

export function restoreCtx(ctx) {
	ctx.restore();
}

export function startDrawing(id, drawWith) {
	const ctx = document.getElementById(id).getContext("2d");
	window.requestAnimationFrame((timestamp) => {
		draw(timestamp, timestamp, ctx, drawWith);
	});
}

let framesDrawn = [];
let lastFpsTimestamp = 0;

function draw(timestamp, starting_timestamp, ctx, drawWith) {
	let step = (timestamp - starting_timestamp) / 1000;
	framesDrawn.push(step);

	const timeElapsed = step - lastFpsTimestamp;
	if (timeElapsed >= 1) {
		const fps = framesDrawn.length / timeElapsed;
		// console.log(`Running at ${fps.toFixed(2)} FPS`);
		lastFpsTimestamp = step;
		framesDrawn = [];
	}

	ctx.clearRect(0, 0, ctx.canvas.width, ctx.canvas.height);
	drawWith(ctx, step);

	window.requestAnimationFrame((timestamp) => { draw(timestamp, starting_timestamp, ctx, drawWith) });
}
