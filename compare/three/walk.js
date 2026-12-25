import * as THREE from 'three';
import { PointerLockControls } from 'three/addons/controls/PointerLockControls.js';
import { Octree } from 'three/addons/math/Octree.js';
import { Capsule } from 'three/addons/math/Capsule.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x10131a);
scene.add(new THREE.AmbientLight(0x2b3040, 3));

const camera = new THREE.PerspectiveCamera(65, 1, 0.05, 500);
camera.position.set(0, 1.7, 5);

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}

const words = document.createElement('div');
words.style = 'position: fixed; left: 16px; top: 12px; font: 16px sans-serif; color: white';
words.textContent = 'Click to look round. W, A, S, D: walk. Shift: fast. Space: jump. Escape: mouse.';
document.body.append(words);

const stone = { color: 0xd8cfc0, roughness: 0.85 };
mesh(new THREE.BoxGeometry(10, 0.2, 40), { color: 0x7a5c43, roughness: 0.35 }, 0, -0.1, -12);
mesh(new THREE.BoxGeometry(10, 5, 0.3), stone, 0, 2.5, -32);
const column = new THREE.CylinderGeometry(0.35, 0.35, 5, 48);
for (const side of [-1, 1]) {
  mesh(new THREE.BoxGeometry(0.3, 5, 40), stone, side * 5, 2.5, -12);
  for (let i = 0; i < 6; i++) mesh(column, stone, side * 3, 2.5, 2 - i * 5);
}
const world = new Octree().fromGraphNode(scene);
for (let i = 0; i < 3; i++) {
  const lamp = new THREE.PointLight(0xffc078, 18, 14);
  lamp.position.set(0, 3.6, -0.5 - i * 10);
  lamp.castShadow = true;
  lamp.add(new THREE.Mesh(new THREE.SphereGeometry(0.12), new THREE.MeshBasicMaterial({ color: 0xfff3bf })));
  scene.add(lamp);
}

const look = new PointerLockControls(camera, renderer.domElement);
renderer.domElement.addEventListener('click', () => look.lock());
const keys = {};
addEventListener('keydown', event => { keys[event.code] = 1; });
addEventListener('keyup', event => { keys[event.code] = 0; });
const axis = (less, more) => (keys[more] ?? 0) - (keys[less] ?? 0);

const body = new Capsule(new THREE.Vector3(0, 0.35, 5), new THREE.Vector3(0, 1.45, 5), 0.35);
const speed = new THREE.Vector3();
let grounded = false;

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
}
addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  const seconds = Math.min(clock.getDelta(), 0.05);
  const wish = new THREE.Vector3(axis('KeyA', 'KeyD'), 0, axis('KeyW', 'KeyS')).normalize().multiplyScalar(keys.ShiftLeft ? 8 : 4);
  wish.applyAxisAngle(camera.up, new THREE.Euler().setFromQuaternion(camera.quaternion, 'YXZ').y);
  const part = 1 - Math.exp(-seconds / 0.08);
  speed.x += (wish.x - speed.x) * part;
  speed.z += (wish.z - speed.z) * part;
  speed.y -= 9.8 * seconds;
  if (grounded && keys.Space) speed.y = 4.6;
  body.translate(speed.clone().multiplyScalar(seconds));
  body.translate(new THREE.Vector3(0, 0, Math.min(7 - body.end.z, 0)));
  const hit = world.capsuleIntersect(body);
  grounded = hit && hit.normal.y > 0.5;
  if (hit) {
    body.translate(hit.normal.multiplyScalar(hit.depth));
    if (grounded) speed.y = Math.max(speed.y, 0);
  }
  camera.position.copy(body.end).y += 0.24;
  renderer.render(scene, camera);
});
