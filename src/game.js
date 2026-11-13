// Game: ties the world together and runs the state machine
// (title → play → pause/death/victory). Rendering uses the 2D canvas context.
// Simulation is driven by fixed-step update(dt); render(alpha) draws a frame.
import { VIEW, TILE, COLORS } from "./config.js";
import { AABB } from "./core/aabb.js";
import { Camera } from "./core/camera.js";
import { Particles } from "./core/particles.js";
import { T } from "./world/tilemap.js";
import { buildLevel1, GATE_COL } from "./world/level1.js";
import { Player } from "./entities/player.js";
import { makeEnemy } from "./entities/enemy.js";
import { Boss } from "./entities/boss.js";
import { drawHUD, centerText, text } from "./ui/hud.js";
import { drawTitle, drawPause, drawDeath, drawVictory } from "./ui/menus.js";
import { saveCheckpoint, loadCheckpoint } from "./save.js";

export const GState = { TITLE: "title", PLAY: "play", PAUSE: "pause", DEATH: "death", VICTORY: "victory" };

export class Game {
  constructor(ctx, audio) {
    this.ctx = ctx;
    this.audio = audio;
    this.state = GState.TITLE;
    this.t = 0;
    this.deathT = 0;
    this.hitStop = 0;
    this.checkpoint = null;
    this._loadLevel();
  }

  _loadLevel() {
    const lvl = buildLevel1();
    this.map = lvl.map;
    this.bounds = lvl.bounds;
    this.spawns = lvl.spawns;
    this.camera = new Camera(this.bounds);
    this.particles = new Particles();
    this.projectiles = [];

    const saved = loadCheckpoint();
    this.checkpoint = saved?.checkpoint || { ...lvl.spawns.player };
    this._spawnAll();
  }

  _spawnAll() {
    const s = this.spawns;
    this.player = new Player(this.checkpoint.x, this.checkpoint.y);
    this.enemies = s.enemies.map(makeEnemy);
    this.boss = new Boss(s.boss.x, s.boss.y);
    this.boss.activated = false;
    this.bossSealed = false;
    this.bossDefeated = false;
    this._unsealGate();
    this.projectiles = [];
    this.bench = new AABB(s.bench.x, s.bench.y, TILE, TILE * 2);
  }

  // --- world interface for entities ---------------------------------------
  get world() {
    return {
      map: this.map, player: this.player, enemies: this.enemies, boss: this.boss,
      particles: this.particles, audio: this.audio, camera: this.camera,
      spawnProjectile: (p) => this.projectiles.push(p),
      onHitStop: (t) => { this.hitStop = Math.max(this.hitStop, t); },
    };
  }

  _sealGate() {
    for (let y = 10; y <= 27; y++) this.map.data[y * this.map.cols + GATE_COL] = T.SOLID;
    this.bossSealed = true;
  }
  _unsealGate() {
    for (let y = 10; y <= 27; y++) {
      const i = y * this.map.cols + GATE_COL;
      if (this.map.data[i] === T.SOLID) this.map.data[i] = T.EMPTY;
    }
    this.bossSealed = false;
  }

  // ---------------------------------------------------------------- update
  update(dt, input) {
    this.t += dt;
    switch (this.state) {
      case GState.TITLE:
        if (input.jumpPressed || input.confirmPressed) this.state = GState.PLAY;
        break;
      case GState.PLAY:
        if (input.pausePressed) { this.state = GState.PAUSE; break; }
        this._updatePlay(dt, input);
        break;
      case GState.PAUSE:
        if (input.pausePressed) this.state = GState.PLAY;
        else if (input.confirmPressed) { this._respawn(); this.state = GState.PLAY; }
        break;
      case GState.DEATH:
        this.deathT += dt;
        if (this.deathT > 0.6 && (input.jumpPressed || input.confirmPressed)) {
          this._respawn(); this.state = GState.PLAY;
        }
        break;
      case GState.VICTORY:
        this._updatePlay(dt, input); // keep world alive; player can walk out
        if (input.confirmPressed) this.state = GState.PLAY;
        break;
    }
  }

  _updatePlay(dt, input) {
    // hit-stop freeze for punchy combat
    if (this.hitStop > 0) { this.hitStop -= dt; this.camera.follow(this.player.box(), dt, this.player.facing); return; }

    const w = this.world;
    this.player.update(dt, input, w);

    const survivors = [];
    for (const e of this.enemies) {
      e.update(dt, w);
      if (e.dead) this._enemyDeath(e);   // emit FX once, then drop it
      else survivors.push(e);
    }
    this.enemies = survivors;

    // boss trigger
    if (!this.boss.activated && !this.bossDefeated && this.player.x > this.spawns.bossTriggerX) {
      this.boss.activated = true;
      this._sealGate();
      this.camera.shake(5, 0.4);
    }
    if (this.boss.activated && !this.boss.dead) this.boss.update(dt, w);
    if (this.boss.dead && !this.bossDefeated) {
      this.bossDefeated = true;
      this._unsealGate();
      this.particles.emit(this.boss.hurtbox().cx, this.boss.hurtbox().cy, { count: 40, color: "#c86bf0", speedMax: 180, gravity: 40 });
      this.camera.shake(8, 0.6);
      this.state = GState.VICTORY;
    }

    // projectiles
    for (const p of this.projectiles) {
      p.update(dt, this.map);
      if (!p.dead && !this.player.invuln && _ov(p.hurtbox(), this.player.hurtbox())) {
        this.player.hurt(p.damage, p.x, w); p.dead = true;
      }
    }
    this.projectiles = this.projectiles.filter((p) => !p.dead);

    // checkpoint bench
    if (this.player.onGround && _ov(this.bench, this.player.box())) {
      if (this.player.hp < this.player.maxHp || this.player.soul < 9) {
        this.player.hp = this.player.maxHp;
        this.player.soul = 9;
        this.particles.emit(this.player.box().cx, this.player.box().cy, { count: 10, color: "#8fe3ff", gravity: -20 });
      }
      this.checkpoint = { x: this.bench.x, y: this.bench.y - 2 };
      saveCheckpoint({ checkpoint: this.checkpoint });
    }

    this.particles.update(dt);
    this.camera.follow(this.player.box(), dt, this.player.facing);

    if (this.player.dead && this.state === GState.PLAY) {
      this.state = GState.DEATH; this.deathT = 0;
    }
  }

  _enemyDeath(e) {
    this.particles.emit(e.hurtbox().cx, e.hurtbox().cy, { count: 16, color: "#e77d8e", speedMax: 150 });
    this.audio?.hit();
  }

  _respawn() {
    // Reset the run from the last checkpoint (enemies/boss restored).
    this._unsealGate();
    this._spawnAll();
    this.deathT = 0;
  }

  // ---------------------------------------------------------------- render
  render() {
    const ctx = this.ctx;
    ctx.save();
    this._drawBackground(ctx);

    if (this.state === GState.TITLE) { ctx.restore(); drawTitle(ctx, this.t); return; }

    const cam = this.camera.offset();
    this._drawTiles(ctx, cam);

    // entities
    for (const e of this.enemies) e.render(ctx, cam);
    if (this.boss.activated && !this.boss.dead) this.boss.render(ctx, cam);
    for (const p of this.projectiles) p.render(ctx, cam);
    this._drawBench(ctx, cam);
    this._drawPlayer(ctx, cam);
    this.particles.render(ctx, cam);

    ctx.restore();
    drawHUD(ctx, this.player, this.boss.activated ? this.boss : null);

    if (this.state === GState.PAUSE) drawPause(ctx);
    else if (this.state === GState.DEATH) drawDeath(ctx, this.deathT);
    else if (this.state === GState.VICTORY) drawVictory(ctx);
  }

  _drawBackground(ctx) {
    const g = ctx.createLinearGradient(0, 0, 0, VIEW.h);
    g.addColorStop(0, COLORS.bgFar);
    g.addColorStop(1, COLORS.bgNear);
    ctx.fillStyle = g;
    ctx.fillRect(0, 0, VIEW.w, VIEW.h);
    // parallax pillars
    const off = this.camera.x * 0.3;
    ctx.fillStyle = "rgba(30,40,70,0.5)";
    for (let i = 0; i < 10; i++) {
      const x = ((i * 90 - off) % (VIEW.w + 120)) - 60;
      ctx.fillRect(x, 40, 24, VIEW.h - 40);
    }
  }

  _drawTiles(ctx, cam) {
    const x0 = Math.max(0, Math.floor(cam.x / TILE));
    const y0 = Math.max(0, Math.floor(cam.y / TILE));
    const x1 = Math.min(this.map.cols - 1, Math.ceil((cam.x + VIEW.w) / TILE));
    const y1 = Math.min(this.map.rows - 1, Math.ceil((cam.y + VIEW.h) / TILE));
    for (let cy = y0; cy <= y1; cy++) {
      for (let cx = x0; cx <= x1; cx++) {
        const t = this.map.at(cx, cy);
        if (t === T.EMPTY) continue;
        const px = cx * TILE - cam.x, py = cy * TILE - cam.y;
        if (t === T.SOLID) {
          ctx.fillStyle = COLORS.tile; ctx.fillRect(px, py, TILE, TILE);
          ctx.fillStyle = COLORS.tileEdge; ctx.fillRect(px, py, TILE, 2);
        } else if (t === T.HAZARD) {
          ctx.fillStyle = COLORS.hazard;
          for (let s = 0; s < TILE; s += 4) {
            ctx.beginPath();
            ctx.moveTo(px + s, py + TILE); ctx.lineTo(px + s + 2, py + 4); ctx.lineTo(px + s + 4, py + TILE);
            ctx.fill();
          }
        } else if (t === T.ONEWAY) {
          ctx.fillStyle = COLORS.tileEdge; ctx.fillRect(px, py, TILE, 4);
        }
      }
    }
  }

  _drawBench(ctx, cam) {
    const x = Math.round(this.bench.x - cam.x), y = Math.round(this.bench.y - cam.y);
    ctx.fillStyle = "#3a5a7a";
    ctx.fillRect(x, y + TILE, TILE, 3);
    ctx.fillRect(x + 1, y + TILE - 5, 2, 6);
    ctx.fillRect(x + TILE - 3, y + TILE - 5, 2, 6);
  }

  _drawPlayer(ctx, cam) {
    const p = this.player;
    const b = p.box();
    const x = Math.round(b.x - cam.x), y = Math.round(b.y - cam.y);
    // i-frame blink
    if (p.iFrames > 0 && Math.floor(this.t * 30) % 2 === 0) return;
    ctx.fillStyle = p.dashT > 0 ? COLORS.playerDash : COLORS.player;
    ctx.fillRect(x, y, p.w, p.h);
    // cloak accent + eye
    ctx.fillStyle = "#1a2740";
    const ex = p.facing > 0 ? x + p.w - 4 : x + 2;
    ctx.fillRect(ex, y + 3, 2, 3);
    // attack arc
    if (p.attacking) {
      const hb = p.attackHitbox();
      ctx.fillStyle = "rgba(220,246,255,0.35)";
      ctx.fillRect(Math.round(hb.x - cam.x), Math.round(hb.y - cam.y), hb.w, hb.h);
    }
    // heal glow
    if (p.state === "heal") {
      ctx.strokeStyle = "#8fe3ff";
      ctx.strokeRect(x - 1, y - 1, p.w + 2, p.h + 2);
    }
  }
}

function _ov(a, b) {
  return a.left < b.right && a.right > b.left && a.top < b.bottom && a.bottom > b.top;
}
