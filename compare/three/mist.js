import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xd6c5b4);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(0.8, 2.3, 7);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 1.7, -3);
controls.enableDamping = true;

const sun = new THREE.DirectionalLight(0xffd8a8, 2);
sun.position.set(9, 7, -14);
sun.castShadow = true;
sun.shadow.camera.left = sun.shadow.camera.bottom = -24;
sun.shadow.camera.right = sun.shadow.camera.top = 24;
sun.shadow.mapSize.set(2048, 2048);
scene.add(sun);

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}
mesh(new THREE.PlaneGeometry(120, 120), { color: 0x8f927c, roughness: 0.95 }).rotation.x = -Math.PI / 2;
const stone = { color: 0xc9bfae, roughness: 0.85 };
for (let i = 0; i < 16; i++) {
  const x = i % 2 === 0 ? -2.6 : 2.6;
  const z = 2 - Math.floor(i / 2) * 3.2;
  mesh(new THREE.BoxGeometry(1.2, 0.35, 1.2), stone, x, 0.175, z);
  if (i !== 5) mesh(new THREE.CylinderGeometry(0.42, 0.42, 3.6, 48), stone, x, 2.15, z);
  if (i !== 5 && i !== 8) mesh(new THREE.BoxGeometry(1.2, 0.35, 1.2), stone, x, 4.12, z);
  if (i < 14 && ![3, 5, 6, 8].includes(i)) mesh(new THREE.BoxGeometry(1, 0.5, 3.2), stone, x, 4.54, z - 1.6);
  if (i % 4 === 1 || i % 4 === 2) {
    const lamp = new THREE.PointLight(0xffa94d, 5, 7);
    lamp.position.set(x * 0.67, 1.5, z);
    lamp.add(new THREE.Mesh(new THREE.SphereGeometry(0.16), new THREE.MeshStandardMaterial({ color: 0x1a1205, emissive: 0xffa94d, emissiveIntensity: 9 })));
    scene.add(lamp);
  }
}
for (let i = 0; i < 5; i++) mesh(new THREE.BoxGeometry(7, 0.3, 1), { color: 0xb8ad9a, roughness: 0.9 }, 0, 0.15 + i * 0.3, -24 - i * 0.9);

const fog = scene.fog = new THREE.FogExp2(0x9eadc2, 0.05);
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const dark = new GTAOPass(scene, camera);
composer.addPass(dark);
const bloom = new UnrealBloomPass(new THREE.Vector2(innerWidth, innerHeight), 0.7, 0.6, 1);
composer.addPass(bloom);
composer.addPass(new OutputPass());
addEventListener('keydown', event => {
  if (event.code === 'Digit1') scene.fog = scene.fog ? null : fog;
  if (event.code === 'Digit2') bloom.enabled = !bloom.enabled;
  if (event.code === 'Digit3') dark.enabled = !dark.enabled;
});

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
  composer.setSize(innerWidth, innerHeight);
}
addEventListener('resize', resize);
resize();

renderer.setAnimationLoop(() => {
  controls.update();
  composer.render();
});
