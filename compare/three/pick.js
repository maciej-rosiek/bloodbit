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
camera.position.set(3.9, 7.2, 5.7);
const controls = new OrbitControls(camera, renderer.domElement);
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
mesh(new THREE.PlaneGeometry(12, 12), { color: 0xe9ecef, roughness: 0.9 }).rotation.x = -Math.PI / 2;
const geometries = [new THREE.BoxGeometry(0.9, 0.9, 0.9), new THREE.SphereGeometry(0.5, 48, 24), new THREE.ConeGeometry(0.5, 1, 48)];
const things = [];
for (let i = 0; i < 25; i++) things.push(mesh(geometries[i % 3], { color: 0x3b6fd4 }, i % 5 * 1.5 - 3, 0.5, Math.floor(i / 5) * 1.5 - 3));

const pin = new THREE.Group();
const needle = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.6), new THREE.MeshBasicMaterial({ color: 0xffd43b }));
needle.position.z = 0.3;
needle.rotation.x = Math.PI / 2;
needle.raycast = () => {};
pin.add(needle);
scene.add(pin);

const words = document.createElement('div');
words.style = 'position: fixed; left: 16px; top: 12px; font: 16px sans-serif; color: white';
document.body.append(words);

const mouse = new THREE.Vector2();
const ray = new THREE.Raycaster();
const jumps = new Map();
let clicked = false;
addEventListener('pointermove', event => mouse.set(event.clientX / innerWidth * 2 - 1, 1 - event.clientY / innerHeight * 2));
addEventListener('pointerdown', () => { clicked = true; });

function bounce(t) {
  const [start, floor] = t < 1 / 2.75 ? [0, 0] : t < 2 / 2.75 ? [1.5, 0.75] : t < 2.5 / 2.75 ? [2.25, 0.9375] : [2.625, 0.984375];
  return 7.5625 * (t - start / 2.75) ** 2 + floor;
}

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
  for (const [thing, time] of jumps) {
    const now = Math.min(time + seconds / 0.8, 1);
    thing.position.y = 1.7 - 1.2 * bounce(now);
    if (now < 1) jumps.set(thing, now); else jumps.delete(thing);
  }
  ray.setFromCamera(mouse, camera);
  const hit = ray.intersectObjects(scene.children)[0];
  for (const thing of things) thing.material.color.set(0x3b6fd4);
  pin.visible = hit !== undefined;
  words.textContent = hit ? `${hit.distance.toFixed(2)} m away` : 'nothing';
  if (hit) {
    pin.position.copy(hit.point);
    pin.lookAt(hit.point.clone().add(hit.face.normal.clone().transformDirection(hit.object.matrixWorld)));
    if (things.includes(hit.object)) {
      hit.object.material.color.multiplyScalar(2);
      if (clicked && !jumps.has(hit.object)) jumps.set(hit.object, 0);
    }
  }
  clicked = false;
  controls.update();
  renderer.render(scene, camera);
});
