// Stateless public redirect. No database or credentials are accessed.
const headers={"Cache-Control":"no-store","Referrer-Policy":"no-referrer","X-Content-Type-Options":"nosniff","Content-Type":"text/plain; charset=utf-8"};
Deno.serve((req)=>{
 const path=new URL(req.url).pathname;
 if(req.method!=="GET"&&req.method!=="HEAD")return new Response("Method not allowed",{status:405,headers:{...headers,Allow:"GET, HEAD"}});
 if(path.endsWith("/radquiz-invite/health"))return new Response(req.method==="HEAD"?null:"RadQuiz invitation service ready",{status:200,headers});
 const match=path.match(/\/radquiz-invite\/([0-9a-f]{24})\/?$/i);
 if(!match)return new Response(req.method==="HEAD"?null:"Invalid Radiology Trivia invitation.",{status:404,headers});
 const token="t-"+match[1].toLowerCase();
 return new Response(req.method==="HEAD"?null:"Open Radiology Trivia and paste this invitation code: "+token,{status:302,headers:{...headers,Location:"radiologytrivia://duel/"+token}});
});