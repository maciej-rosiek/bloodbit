import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(2.6, 4.7, 7.2);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 1, 0);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xffffff, 3);
sun.position.set(-4, 7, 4);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -8;
sun.shadow.camera.right = sun.shadow.camera.top = 8;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}
mesh(new THREE.PlaneGeometry(24, 24), { color: 0x343a40, roughness: 0.8 }).rotation.x = -Math.PI / 2;
const listener = new THREE.AudioListener();
camera.add(listener);
const { context } = listener;
addEventListener('pointerdown', () => context.resume());

const ding = context.createBuffer(1, 66150, 44100);
const numbers = ding.getChannelData(0);
for (let i = 0; i < numbers.length; i++) {
  const t = i / 44100;
  const tone = t * Math.PI * 2 * 440;
  numbers[i] = (Math.sin(tone) * Math.exp(t * -4) + Math.sin(tone * 2.76) * 0.4 * Math.exp(t * -8) + Math.sin(tone * 5.4) * 0.2 * Math.exp(t * -14)) * 0.4;
}

const echo = context.createBuffer(2, 88200, 44100);
for (const side of [0, 1]) {
  const noise = echo.getChannelData(side);
  for (let i = 0; i < noise.length; i++) noise[i] = (Math.random() * 2 - 1) * Math.exp(i / -15000);
}
const room = context.createConvolver();
room.buffer = echo;
const wet = context.createGain();
wet.gain.value = 0.25;
room.connect(wet).connect(listener.getInput());

const ball = new THREE.SphereGeometry(0.25, 48, 24);
const bells = [0, 2, 4, 7, 9, 12, 14, 16].map((step, i) => {
  const x = i * 1.1 - 3.85;
  const bar = mesh(new THREE.BoxGeometry(0.9, 0.2, 3 - i * 0.2), { color: new THREE.Color().setHSL(i / 8, 0.85, 0.64), roughness: 0.3, metalness: 0.5 }, x, 0.5);
  const sound = new THREE.PositionalAudio(listener);
  sound.setBuffer(ding);
  sound.setRefDistance(4);
  sound.setVolume(0.6);
  sound.setPlaybackRate(2 ** (step / 12));
  sound.gain.connect(room);
  bar.add(sound);
  return { bar, sound, ball: mesh(ball, { color: 0xf1f3f5, roughness: 0.25 }, x, 0.85), height: 0, speed: 0, jump: 4 + i * 5 % 8 * 0.35, glow: 0 };
});

let still = false;
addEventListener('keydown', event => { if (event.code === 'Space') still = !still; });

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
}
addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  const seconds = clock.getDelta();
  for (const bell of still ? [] : bells) {
    bell.speed -= 6 * seconds;
    bell.height += bell.speed * seconds;
    bell.glow = Math.max(bell.glow - seconds * 3, 0);
    if (bell.height <= 0) {
      bell.height = 0;
      bell.speed = bell.jump;
      bell.glow = 1;
      if (bell.sound.isPlaying) bell.sound.stop();
      if (context.state === 'running') bell.sound.play();
    }
    bell.ball.position.y = 0.85 + bell.height;
    bell.bar.scale.set(1 + bell.glow * 0.12, 1 - bell.glow * 0.4, 1);
  }
  controls.update();
  renderer.render(scene, camera);
});
