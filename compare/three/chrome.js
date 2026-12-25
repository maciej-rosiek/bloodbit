import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xbfd9ed);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 0.5));

const camera = new THREE.PerspectiveCamera(45, 1, 0.05, 500);
camera.position.set(0.8, 2.5, 6.5);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 1.7, 0);
controls.enableDamping = true;

function mesh(geometry, material, x = 0, y = 0, z = 0) {
  const made = new THREE.Mesh(geometry, new THREE.MeshStandardMaterial(material));
  made.position.set(x, y, z);
  made.castShadow = made.receiveShadow = true;
  scene.add(made);
  return made;
}

mesh(new THREE.BoxGeometry(12, 0.2, 12), { color: 0x3b3230, roughness: 0.22 }, 0, -0.1);
mesh(new THREE.BoxGeometry(12, 0.2, 12), { color: 0xe9e4da, roughness: 0.95 }, 0, 5.1);
for (const [x, z, wide, deep, color] of [[-6.1, 0, 0.2, 12, 0xb5452c], [6.1, 0, 0.2, 12, 0x2f6f8f], [0, -6.1, 12, 0.2, 0xd9cfb8], [0, 6.1, 12, 0.2, 0x6a8f4a]]) mesh(new THREE.BoxGeometry(wide, 5, deep), { color, roughness: 0.9 }, x, 2.5, z);
for (const x of [-3, 0, 3]) {
  mesh(new THREE.BoxGeometry(0.25, 0.08, 7), { color: 0, emissive: 0xfff1d6, emissiveIntensity: 5 }, x, 4.9);
  const lamp = new THREE.PointLight(0xfff1d6, 15, 12);
  lamp.position.set(x, 4.4, 0);
  lamp.castShadow = x === 0;
  scene.add(lamp);
}
const metals = [];
for (let i = 0; i < 6; i++) {
  const x = i * 1.6 - 4;
  mesh(new THREE.CylinderGeometry(0.5, 0.5, 0.7, 48), { color: 0xcfc8bb }, x, 0.35, 0.6);
  metals.push(mesh(new THREE.SphereGeometry(0.62, 48, 24), { color: i % 2 === 0 ? 0xf4f4f2 : 0xffc861, metalness: 1, roughness: i * 0.16 + 0.02 }, x, 1.32, 0.6));
}
const ring = mesh(new THREE.TorusGeometry(0.95, 0.3, 24, 64), { color: 0xf6f6f6, metalness: 1, roughness: 0.04 }, 0, 2.7, -2.2);
ring.rotation.set(2.8, 0.3, 0);
metals.push(ring);

for (const metal of metals) metal.visible = false;
const target = new THREE.WebGLCubeRenderTarget(256, { type: THREE.HalfFloatType });
const seen = new THREE.CubeCamera(0.1, 50, target);
seen.position.y = 2.2;
seen.update(renderer, scene);
for (const metal of metals) metal.visible = true;
scene.environment = new THREE.PMREMGenerator(renderer).fromCubemap(target.texture).texture;
addEventListener('keydown', event => { if (event.code === 'Digit1') scene.environmentIntensity = 1 - scene.environmentIntensity; });

const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
composer.addPass(new GTAOPass(scene, camera));
composer.addPass(new OutputPass());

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
