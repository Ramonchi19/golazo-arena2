// Corre DENTRO de la página del juego (three r128): saca la arena armada (cancha, porterías, reja, módulo de la arena)
// como JSON con geometrías, materiales y texturas, para convertirla a GLB (tools/claude/godot/arena2glb.py) y usarla en Godot.
window.__dumpArena=function(){
  const pm=new Set(players.map(q=>q.mesh.root));
  const roots=[];scene.children.forEach((o,i)=>{if(o.isLight||pm.has(o)||o===ballMesh||o.isSprite||o.isPoints)return;
    if(o.name==='glass'||o===fieldMesh||o===outerMesh||o===ARENA_ROOT||o===fenceGroup||NETS.some(n=>n.panels&&n.panels.some(p=>p.mesh===o))||GOAL_STD.includes(o)||(window.GOAL_THEME&&o===GOAL_THEME)||(typeof arenaGroup!=='undefined'&&o===arenaGroup))roots.push(o);});
  if(typeof ARENA_ROOT!=='undefined'&&ARENA_ROOT&&!roots.includes(ARENA_ROOT))roots.push(ARENA_ROOT);
  const tex={},geo={},items=[],b64=a=>{const u=new Uint8Array(a.buffer,a.byteOffset,a.byteLength);let s='';for(let i=0;i<u.length;i+=0x8000)s+=String.fromCharCode.apply(null,u.subarray(i,i+0x8000));return btoa(s);};
  const texId=t=>{if(!t||!t.image)return null;if(tex[t.uuid])return t.uuid;const im=t.image;try{const c=document.createElement('canvas');c.width=im.width||im.videoWidth;c.height=im.height||im.videoHeight;if(!c.width)return null;const g=c.getContext('2d');
      g.drawImage(im,0,0);
      tex[t.uuid]={png:c.toDataURL('image/png'),wrap:t.wrapS===THREE.RepeatWrapping?1:0,rep:[t.repeat.x,t.repeat.y],off:[t.offset.x,t.offset.y],near:t.magFilter===THREE.NearestFilter?1:0,fy:t.flipY===false?0:1};}catch(e){return null;}return t.uuid;};
  const matOf=m=>{if(!m)return null;const r={type:m.type,color:m.color?m.color.toArray():[1,1,1],map:texId(m.map),op:m.opacity,tr:!!m.transparent,at:m.alphaTest||0,side:m.side,vc:!!m.vertexColors,em:m.emissive?m.emissive.toArray():[0,0,0],emi:m.emissiveIntensity||1,add:m.blending===THREE.AdditiveBlending?1:0,dw:m.depthWrite!==false?1:0,lz:m.userData&&m.userData._lz?1:0};
    if(r.lz&&m.userData._lzcolor)r.color=m.userData._lzcolor.toArray();if(r.lz&&m.userData._lzemissive)r.em=m.userData._lzemissive.toArray();return r;};
  const geoId=g=>{if(geo[g.uuid])return g.uuid;const a=g.attributes,o={};
    if(!a.position)return null;o.p=b64(Float32Array.from(a.position.array.length===a.position.count*3?a.position.array:Array.from({length:a.position.count*3},(_,i)=>a.position.getComponent?a.position.getComponent(Math.floor(i/3),i%3):[a.position.getX,a.position.getY,a.position.getZ][i%3].call(a.position,Math.floor(i/3)))));
    if(!a.normal){g.computeVertexNormals();}o.n=b64(Float32Array.from({length:a.position.count*3},(_,i)=>[a.normal.getX,a.normal.getY,a.normal.getZ][i%3].call(a.normal,Math.floor(i/3))));
    if(a.uv)o.u=b64(Float32Array.from({length:a.uv.count*2},(_,i)=>[a.uv.getX,a.uv.getY][i%2].call(a.uv,Math.floor(i/2))));
    if(a.color)o.c=b64(Float32Array.from({length:a.color.count*3},(_,i)=>[a.color.getX,a.color.getY,a.color.getZ][i%3].call(a.color,Math.floor(i/3))));
    if(g.index)o.i=b64(Uint32Array.from(g.index.array));o.g=g.groups.map(q=>[q.start,q.count,q.materialIndex]);geo[g.uuid]=o;return g.uuid;};
  const M4=new THREE.Matrix4(),W=new THREE.Matrix4();
  const dbg=[];for(const r of roots){const n0=items.length;r.updateMatrixWorld(true);r.traverseVisible(o=>{if(!o.isMesh||o.isSkinnedMesh)return;const gid=geoId(o.geometry);if(!gid)return;
    const mats=(Array.isArray(o.material)?o.material:[o.material]).map(matOf);
    if(o.isInstancedMesh){for(let k=0;k<o.count;k++){o.getMatrixAt(k,M4);W.multiplyMatrices(o.matrixWorld,M4);const ic=o.instanceColor?[o.instanceColor.getX(k),o.instanceColor.getY(k),o.instanceColor.getZ(k)]:null;items.push({g:gid,m:mats,w:W.toArray(),ic,sh:o.castShadow?1:0,rs:o.receiveShadow?1:0});}}
    else items.push({g:gid,m:mats,w:o.matrixWorld.toArray(),sh:o.castShadow?1:0,rs:o.receiveShadow?1:0,nm:o.name||''});});{let a=0,v=0,nog=0;r.traverse(q=>{if(q.isMesh)a++;});r.traverseVisible(q=>{if(q.isMesh){v++;if(!geoId(q.geometry))nog++;}});dbg.push(r.type+':'+(items.length-n0)+'/'+a+'/'+v+'/'+nog+'/'+r.visible);}}
  // sprites (brillos, sol, faroles): posición, escala, color, textura
  const spr=[];for(const r of roots)r.traverseVisible(o=>{if(!o.isSprite)return;const v=new THREE.Vector3(),s=new THREE.Vector3();o.getWorldPosition(v);o.getWorldScale(s);spr.push({p:v.toArray(),s:[s.x,s.y],m:matOf(o.material)});});
  const lights=[];scene.traverse(o=>{if(o.isPointLight&&o.visible){const v=new THREE.Vector3();o.getWorldPosition(v);lights.push({p:v.toArray(),c:o.color.toArray(),i:o.intensity,d:o.distance,k:o.decay});}});
  return JSON.stringify({dbg,nroots:roots.length,tex,geo,items,spr,lights,sky:scene.background&&scene.background.isColor?scene.background.toArray():null,fog:scene.fog?{c:scene.fog.color.toArray(),n:scene.fog.near,f:scene.fog.far}:null,
    luz:window.GZ_LUZ&&GZ_LUZ.active?GZ_LUZ.profile():null,cam:{p:camera.position.toArray(),q:camera.quaternion.toArray(),fov:camera.fov},
    players:players.map(p=>{const m=p.mesh,a=m.L&&m.curA&&m.L[m.curA]||(m.A&&m.A[m.curA]);return {id:p.card&&p.card.id,t:p.team,gk:!!p.gk,pos:m.root.position.toArray(),ry:m.root.rotation.y,tilt:m.tilt?m.tilt.rotation.toArray().slice(0,3):null,anim:m.curA,at:a?a.time:0,kit:TEAMKIT[p.team]&&TEAMKIT[p.team].id,side:TEAMKIT[p.team]&&TEAMKIT[p.team].side};}),
    ball:ballMesh?ballMesh.position.toArray():null});};
