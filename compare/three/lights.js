import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x0b0c0f);
scene.add(new THREE.AmbientLight(0x16181d, 3));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(2.4, 7.5, 7.7);
const controls = new OrbitControls(camera, renderer.domElement);
controls.enableDamping = true;

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}

const sun = new THREE.DirectionalLight(0xbac8ff, 0.4);
sun.position.set(2, 6, -5);
sun.castShadow = true;
scene.add(sun);

for (const [x, color] of [[-5, 0xff6b6b], [5, 0x4dabf7]]) {
  const spot = new THREE.SpotLight(color, 120, 20, 0.4, 0.3);
  spot.position.set(x, 5, 3);
  spot.target.position.set(x * 0.3, 0, -1);
  spot.castShadow = true;
  scene.add(spot, spot.target);
}

const lamp = new THREE.PointLight(0xffd8a8, 9, 12);
lamp.castShadow = true;
lamp.add(new THREE.Mesh(new THREE.SphereGeometry(0.08), new THREE.MeshBasicMaterial({ color: 0xffe8cc })));
scene.add(lamp);

mesh(new THREE.PlaneGeometry(24, 24), { color: 0xdee2e6, roughness: 0.7 }).rotation.x = -Math.PI / 2;
mesh(new THREE.SphereGeometry(0.6, 48, 24), { roughness: 0.25 }, 0, 0.6, 0);
const post = new THREE.CylinderGeometry(0.2, 0.2, 1.6, 48);
for (let i = 0; i < 10; i++) {
  const way = i / 10 * Math.PI * 2;
  mesh(post, { color: 0xdee2e6, roughness: 0.7 }, Math.cos(way) * 2.6, 0.8, Math.sin(way) * 2.6);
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
  const way = clock.getElapsedTime() * 0.8;
  lamp.position.set(Math.cos(way) * 1.5, 1.5, Math.sin(way) * 1.5);
  controls.update();
  renderer.render(scene, camera);
});
