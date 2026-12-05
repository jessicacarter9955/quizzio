// Stateless public redirect. No database or credentials are accessed.
const headers={"Cache-Control":"no-store","Referrer-Policy":"no-referrer","X-Content-Type-Options":"nosniff","Content-Type":"text/plain; charset=utf-8"};
Deno.serve((req)=>{
 const url=new URL(req.url);
 const path=url.pathname;
 const head=req.method==="HEAD";
 if(req.method!=="GET"&&!head)return new Response("Method not allowed",{status:405,headers:{...headers,Allow:"GET, HEAD"}});
 if(path.endsWith("/radquiz-invite/health"))return new Response(head?null:"RadQuiz invitation service ready",{status:200,headers});
 const match=path.match(/\/radquiz-invite\/([0-9a-f]{24})\/?$/i);
 if(!match)return new Response(head?null:"Invalid Radiology Trivia invitation.",{status:404,headers});
 const token="t-"+match[1].toLowerCase();
 if(url.searchParams.get("manual")==="1")return new Response(head?null:"Open Radiology Trivia, choose Join challenge and paste this invitation code: "+token,{status:200,headers});
 return new Response(null,{status:302,headers:{...headers,Location:"radiologytrivia://duel/"+token}});
});