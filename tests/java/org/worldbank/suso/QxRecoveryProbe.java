import java.net.*;
import java.nio.file.*;
import java.lang.reflect.*;
import java.util.*;

public final class QxRecoveryProbe {
    static Method method(Class<?> c,String n,Class<?>... p) throws Exception {
        Method m=c.getDeclaredMethod(n,p);m.setAccessible(true);return m;
    }
    static String put(String text,String from,String to){
        if(text.indexOf(from)<0||text.indexOf(from)!=text.lastIndexOf(from))throw new AssertionError("stand-in "+from+" in "+text);
        return text.replace(from,to);
    }
    // Everything must be the same, except how the evaluable columns write IsAnswered().
    static void sameButAnswered(String file,List<?> before,List<?> after){
        if(before.size()!=after.size())throw new AssertionError("rows changed: "+file);
        for(int i=0;i<before.size();i++){
            Map<?,?> a=(Map<?,?>)before.get(i),b=(Map<?,?>)after.get(i);
            if(!a.keySet().equals(b.keySet()))throw new AssertionError("columns changed: "+file);
            for(Object k:a.keySet()){
                String x=String.valueOf(a.get(k)),y=String.valueOf(b.get(k));
                if(String.valueOf(k).endsWith("_tri"))
                    x=x.replaceAll("cond\\(missing\\(\\(!missing\\((\\w+)\\)\\)\\), \\.5, \\(\\(!missing\\(\\1\\)\\)!=0\\)\\)","((!missing($1))!=0)");
                if(!x.equals(y))throw new AssertionError("metadata changed: "+file+" row "+i+" "+k+"\n"+x+"\n"+y);
            }
        }
    }
    public static void main(String[] args) throws Exception {
        Class<?> before=new URLClassLoader(new URL[]{Path.of(args[0]).toUri().toURL()},null).loadClass("org.worldbank.suso.Qx");
        Class<?> after=new URLClassLoader(new URL[]{Path.of(args[1]).toUri().toURL()},null).loadClass("org.worldbank.suso.Qx");
        Method oldParse=method(before,"parse",Path.class),newParse=method(after,"parse",Path.class);
        for(int i=2;i<args.length;i++) {
            Object a=oldParse.invoke(null,Path.of(args[i])), b=newParse.invoke(null,Path.of(args[i]));
            sameButAnswered(args[i],(List<?>)a,(List<?>)b);
        }
        Method oldTri=method(before,"triExpression",String.class,String.class),newTri=method(after,"triExpression",String.class,String.class);
        String[] atoms={"a==1","b!=2","IsAnswered(c)","!IsAnswered(a)","self>0","x.Contains(7)","true","false","x","new[]{1}.Contains(a)","x==\"yes\"","x + y > 10","(x==1)"};
        // The translations that differ from the reference on purpose. The reference
        // translates a stand-in, so everything around the atom is still compared with it.
        // atom, stand-in, its reference text, new text, new text inside a negation
        String[][] changed={
            {"IsAnswered(c)","q1==1","((q1==1)!=0)","((!missing(c))!=0)","((!missing(c))!=0)"},
            {"!IsAnswered(a)","!(q2==1)","((q2==1)!=0)","((!missing(a))!=0)","((!missing(a))!=0)"},
            {"x.Contains(7)","q3==1","((q3==1)!=0)","((inrange(x__7,1,999999999)==1)!=0)",
             "cond(missing(x__7),.5,((inrange(x__7,1,999999999)==1)!=0))"}};
        int n=0,same=0;
        for(String a:atoms)for(String b:atoms)for(String op:new String[]{"&&","||","&","|"}){
            String e="!("+a+") "+op+" ("+b+")",left=a,right=b;
            String[] ca=null,cb=null;
            for(String[] c:changed){if(c[0].equals(a))ca=c;if(c[0].equals(b))cb=c;}
            if(ca!=null)left=ca[1].replace("q","l");
            if(cb!=null)right=cb[1].replace("q","r");
            String av=(String)oldTri.invoke(null,"!("+left+") "+op+" ("+right+")","target"),bv=(String)newTri.invoke(null,e,"target");
            if(ca!=null)av=put(av,ca[2].replace("q","l"),ca[4]);
            if(cb!=null)av=put(av,cb[2].replace("q","r"),cb[3]);
            // Contains() of an unanswered question can be an error, which || must not hide.
            if(op.startsWith("|")&&(a.equals("x.Contains(7)")||op.equals("|")&&b.equals("x.Contains(7)")))
                av="min(("+av+"),((1-(cond(missing(x),.5,0)))))";
            if(!av.equals(bv))throw new AssertionError("expression changed: "+e+"\n"+av+"\n"+bv);
            if(ca==null&&cb==null)same++;
            n++;
        }
        if(n!=676||same!=400)throw new AssertionError("cases compared: "+n+", unchanged: "+same);
        String[][] exact={
            {"IsAnswered(x)","((!missing(x))!=0)"},
            {"IsAnswered(x)==false","(1-(((!missing(x))!=0)))"},
            {"a.Contains(5)","((inrange(a__5,1,999999999)==1)!=0)"},
            {"a.Contains(-98)","((inrange(a__n98,1,999999999)==1)!=0)"},
            {"!a.Contains(5)","(1-(cond(missing(a__5),.5,((inrange(a__5,1,999999999)==1)!=0))))"},
            {"x.InList(1,2,3)","((inlist(x,1,2,3))!=0)"},
            {"x.InRange(1,5)","((inrange(x,1,5))!=0)"},
            {"x.InRange(lo,hi)","cond(missing(x,lo,hi),0,(inrange(x,lo,hi)!=0))"},
            {"a==1 // was b==2 || \"x","((a==1)!=0)"},
            {"a==1 /* || c */ && b==2","min((((a==1)!=0)),(((b==2)!=0)))"}};
        for(String[] c:exact){
            Object v=newTri.invoke(null,c[0],"target");
            if(!c[1].equals(v))throw new AssertionError("translation of "+c[0]+"\n"+c[1]+"\n"+v);
        }
        // Columns of a linked question are positions, so the code is not part of a name.
        Method typed=method(after,"triExpression",String.class,String.class,Map.class);
        Object linked=typed.invoke(null,"a.Contains(5)","target",Collections.singletonMap("a","positional"));
        if(((String)linked).contains("a__5")||((String)linked).equals(".5"))throw new AssertionError("linked Contains: "+linked);
        Path large=Files.createTempFile("suso-large-options", ".html");
        StringBuilder html=new StringBuilder("<div class=\"question-container\"><div class=\"variable_name\">sector</div><div class=\"type\">Single option</div>");
        for(int i=1;i<=5000;i++)html.append("<div class=\"option-value\"><span>").append(i).append("</span><label>Category ").append(i).append(" &amp; detail</label></div>");
        Files.writeString(large,html.append("</div>").toString());
        List<?> rows=(List<?>)newParse.invoke(null,large);
        Map<?,?> row=(Map<?,?>)rows.get(0);
        if(!"5000".equals(row.get("qx_nopts")))throw new AssertionError("option count");
        String values=(String)row.get("qx_optvals");
        if(values.split(" ").length!=5000 || !values.endsWith(" 5000"))throw new AssertionError("allowed values incomplete");
        if(!((String)row.get("qx_optmap")).endsWith("5000\u001eCategory 5000 & detail"))throw new AssertionError("labels incomplete");
        Files.delete(large);
        System.out.println("PASS: "+(args.length-2)+" questionnaire fixtures unchanged; "+n+" expression cases as expected ("+same+" identical to the reference); "+exact.length+" exact translations; 5000 categories and labels complete.");
    }
}
