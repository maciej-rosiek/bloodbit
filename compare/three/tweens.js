import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import * as TWEEN from 'three/addons/libs/tween.module.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(0, 7.2, 7);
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
mesh(new THREE.PlaneGeometry(20, 20), { color: 0xced4da, roughness: 0.9 }).rotation.x = -Math.PI / 2;
const { Linear, Cubic, Back, Bounce, Elastic, Quadratic } = TWEEN.Easing;
const tweens = new TWEEN.Group();
function tween(what, end, seconds, ease, delay = 0) {
  tweens.add(new TWEEN.Tween(what, tweens).to(end, seconds * 1000).easing(ease).repeat(Infinity).yoyo(true).delay(delay * 1000).start());
}
const eases = [Linear.None, Cubic.In, Cubic.Out, Quadratic.InOut, Back.Out, Bounce.Out, Elastic.Out];
eases.forEach((ease, i) => {
  const z = i * 0.7 - 3;
  mesh(new THREE.BoxGeometry(6, 0.05, 0.06), { color: 0x495057 }, 0, 0.03, z);
  tween(mesh(new THREE.SphereGeometry(0.25, 48, 24), { color: new THREE.Color().setHSL(i / 7, 0.85, 0.62), roughness: 0.4 }, -3, 0.3, z).position, { x: 3 }, 2, ease);
});
const boxes = [-2, 0, 2].map(x => mesh(new THREE.BoxGeometry(0.7, 0.7, 0.7), { roughness: 0.4 }, x, 0.7, 2.4));
tween(boxes[0].rotation, { y: 1.5, z: 0.8 }, 1.2, Quadratic.InOut, 0.2);
tween(boxes[1].scale, { x: 0.3, y: 1.8, z: 0.3 }, 1.2, Quadratic.InOut, 0.2);
const red = new THREE.Color(0xe03131);
tween(boxes[2].material.color, { r: red.r, g: red.g, b: red.b }, 1.2, Quadratic.InOut, 0.2);

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
}
addEventListener('resize', resize);
resize();

const clock = new THREE.Clock();
renderer.setAnimationLoop(() => {
  tweens.update();
  controls.update();
  renderer.render(scene, camera);
});
