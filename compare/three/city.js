import * as THREE from 'three';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { CSM } from 'three/addons/csm/CSM.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';

const renderer = new THREE.WebGLRenderer({ antialias: true });
renderer.setPixelRatio(devicePixelRatio);
renderer.shadowMap.enabled = true;
document.body.append(renderer.domElement);

const scene = new THREE.Scene();
scene.background = new THREE.Color(0xdfe3e0);
scene.add(new THREE.HemisphereLight(0x4078cc, 0x5c544d, 2));

const camera = new THREE.PerspectiveCamera(55, 1, 0.05, 900);
camera.position.set(2.1, 2.5, 8.9);
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(1, 1.8, 0);
controls.enableDamping = true;

const csm = new CSM({ camera, parent: scene, cascades: 4, maxFar: 400, mode: 'practical', lightDirection: new THREE.Vector3(-8, -9, -5).normalize(), lightIntensity: 4 });
for (const light of csm.lights) light.color.set(0xffe2b8);
let stepped = true;
addEventListener('keydown', event => {
  if (event.code !== 'Digit1') return;
  stepped = !stepped;
  csm.cascades = stepped ? 4 : 1;
  csm.updateFrustums();
});

const chance = (x, z, which) => {
  const value = Math.sin(x * 127 + z * 311 + which * 74) * 4375.85;
  return value - Math.floor(value);
};
const lists = new Map();
function put(geometry, material, x, y, z, wide, high, deep, color = 0xffffff) {
  if (!lists.has(material)) lists.set(material, { geometry, places: [], colors: [] });
  lists.get(material).places.push(new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion(), new THREE.Vector3(wide, high, deep)));
  lists.get(material).colors.push(new THREE.Color(color));
}
function material(wishes) {
  const made = new THREE.MeshStandardMaterial(wishes);
  csm.setupMaterial(made);
  return made;
}
const cube = new THREE.BoxGeometry();
const ball = new THREE.SphereGeometry(1, 24, 12);
const pole = new THREE.CylinderGeometry(1, 1, 1, 24);
const paving = material({ color: 0xa7a29a, roughness: 0.95 });
const wall = material({ roughness: 0.9 });
const iron = material({ color: 0x3a3f42, roughness: 0.5, metalness: 0.8 });
const bark = material({ color: 0x5c4636, roughness: 0.95 });
const leaves = material({ color: 0x5f8a3c, roughness: 0.95 });
const walls = [0xd9c7a8, 0xb9785a, 0x9aa3a8, 0xe6ddcc, 0x7d8a78];
for (let x = -12; x < 12; x++) {
  for (let z = -12; z < 12; z++) {
    const [a, b] = [x * 34 + 17, z * 34 + 17];
    put(cube, paving, a, 0.08, b, 26, 0.16, 26);
    for (let part = 0; part < 4; part++) {
      const high = 6 + chance(x, z, part) * ((x * 5 + z * 3) % 7 === 0 ? 34 : 12);
      const wide = 8 + chance(x, z, part + 9) * 2;
      put(cube, wall, a + (part % 2 === 0 ? -5.4 : 5.4), high / 2, b + (part < 2 ? -5.4 : 5.4), wide, high, wide, walls[Math.floor(chance(x, z, part + 5) * 4.99)]);
    }
    for (const side of [-12, 12]) {
      put(pole, iron, a + side, 2.2, b, 0.05, 4.4, 0.05);
      for (const along of [-10, 10]) {
        put(pole, bark, a + side, 1.2, b + along, 0.15, 2.4, 0.15);
        put(ball, leaves, a + side, 3.4, b + along, 1.4, 1.7, 1.4);
      }
    }
  }
}
for (const [material, { geometry, places, colors }] of lists) {
  const all = new THREE.InstancedMesh(geometry, material, places.length);
  places.forEach((place, i) => { all.setMatrixAt(i, place); all.setColorAt(i, colors[i]); });
  all.castShadow = all.receiveShadow = true;
  scene.add(all);
}
const ground = new THREE.Mesh(new THREE.PlaneGeometry(1200, 1200), material({ color: 0x6d6f70, roughness: 0.95 }));
ground.rotation.x = -Math.PI / 2;
ground.receiveShadow = true;
scene.add(ground);

scene.fog = new THREE.FogExp2(0xcfd8de, 0.0022);
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
composer.addPass(new GTAOPass(scene, camera));
composer.addPass(new OutputPass());

function resize() {
  renderer.setSize(innerWidth, innerHeight);
  camera.aspect = innerWidth / innerHeight;
  camera.updateProjectionMatrix();
  composer.setSize(innerWidth, innerHeight);
  csm.updateFrustums();
}
addEventListener('resize', resize);
resize();

renderer.setAnimationLoop(() => {
  csm.update();
  controls.update();
  composer.render();
});
