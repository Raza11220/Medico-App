const assert = require("node:assert/strict");
const root = "projects/demo-medico/databases/(default)/documents";
const host = process.env.FIRESTORE_EMULATOR_HOST || "127.0.0.1:8894";
assert.match(host, /^(127\.0\.0\.1|localhost):[0-9]+$/);
const endpoint = "http://" + host + "/v1/" + root;
const uid = "owner" + Date.now();
const user = "/users/" + uid;
const record = user + "/records/sample";
const photo = record + "/assets/photo";
const avatar = user + "/privateImages/avatar";
const encode = (data) => Buffer.from(JSON.stringify(data)).toString("base64url");
function token(id) {
  const now = Math.floor(Date.now() / 1000);
  return encode({alg:"none",typ:"JWT"})+"."+encode({
    aud:"demo-medico",iss:"https://securetoken.google.com/demo-medico",
    sub:id,user_id:id,iat:now,exp:now+3600,auth_time:now,admin:id==="admin",firebase:{sign_in_provider:"custom"},
  })+".";
}
async function request(path, status, writes, who=uid) {
  const response = await fetch(endpoint+path, {
    method: writes ? "POST":"GET",
    headers:{Authorization:"Bearer "+token(who),"Content-Type":"application/json"},
    body:writes ? JSON.stringify({writes}) : undefined,
  });
  const body=await response.text();
  assert.equal(response.status,status,body.slice(0,300));
}
const put = (path, fields) => ({update:{name:root+path,fields}});
const del = (path) => ({delete:root+path});
const bytes = {bytes:{bytesValue:"AQID"}};
async function run(){
  const entry = put(record,{title:{stringValue:"Demo"},notes:{stringValue:""},
    image:{booleanValue:true},privatePhoto:{booleanValue:true}});
  entry.updateTransforms=[{fieldPath:"createdAt",setToServerValue:"REQUEST_TIME"}];
  await request(":commit",403,[put(avatar,{bytes:{stringValue:"bad"}})]);
  await request(":commit",403,[put(avatar,{bytes:{bytesValue:Buffer.alloc(716801).toString("base64")}})]);
  await request(":commit",200,[put(avatar,bytes)]);
  await request(avatar,200);
  await request(avatar,403,null,"stranger");
  await request(":commit",403,[put(photo,bytes)]);
  await request(":commit",403,[entry]);
  await request(":commit",200,[entry,put(photo,bytes)]);
  await request(photo,200);
  await request(photo,403,null,"stranger");
  await request(":commit",403,[del(record)]);
  await request(":commit",403,[del(photo)]);
  await request(":commit",403,[del(photo),del(record)],"stranger");
  await request(":commit",200,[del(record),del(photo),del(avatar)]);
  const ticket = "/complaints/" + uid;
  const screenshot = ticket + "/assets/screenshot";
  const complaint = put(ticket, {
    userId: {stringValue: uid}, subject: {stringValue: "Test"},
    message: {stringValue: "Sample"}, category: {stringValue: "Technical"},
    status: {stringValue: "Open"}, hasScreenshot: {booleanValue: true},
  });
  complaint.updateTransforms = [{fieldPath: "createdAt", setToServerValue: "REQUEST_TIME"}];
  await request(":commit", 403, [complaint]);
  await request(":commit", 403, [put(screenshot, bytes)]);
  await request(":commit", 403, [complaint, put(screenshot, bytes)], "stranger");
  await request(":commit", 403, [complaint, put(screenshot, {bytes: {bytesValue: Buffer.alloc(716801).toString("base64")}})]);
  await request(":commit", 200, [complaint, put(screenshot, bytes)]);
  await request(screenshot, 200);
  await request(screenshot, 200, null, "admin");
  await request(screenshot, 403, null, "stranger");
  await request(":commit", 403, [put(screenshot, bytes)]);
  await request(":commit", 403, [del(screenshot)]);
  delete complaint.update.fields.hasScreenshot;
  complaint.update.name += "-plain";
  await request(":commit", 200, [complaint]);
  const application = "/doctorApplications/" + uid;
  const text = (stringValue) => ({stringValue});
  const fields = {
    name: text("Sample"), registration: text("Test"), specialty: text("Sample"),
    qualification: text("Test"), status: text("pending"),
  };
  const submit = (extras) => ({
    ...put(application, {...fields, ...extras}),
    updateTransforms: [{fieldPath: "updatedAt", setToServerValue: "REQUEST_TIME"}],
  });
  await request(":commit", 200, [submit({})]);
  await request(":commit", 403, [submit({degreeImage: text("test")})]);
  await request(":commit", 403, [submit({certificateImage: {bytesValue: Buffer.alloc(358401).toString("base64")}})]);
  await request(":commit", 403, [submit({status: text("approved")})]);
  await request(":commit", 200, [submit({degreeImage: bytes.bytes, certificateImage: bytes.bytes})]);
  await request(application, 200);
  await request(application, 200, null, "admin");
  await request(application, 403, null, "stranger");
  console.log("14 private photo, 11 complaint and 8 credential emulator checks passed");
}
run().catch(error=>{console.error(error);process.exitCode=1;});
