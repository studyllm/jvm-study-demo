import java.lang.ref.PhantomReference;
import java.lang.ref.Reference;
import java.lang.ref.ReferenceQueue;
import java.lang.ref.SoftReference;
import java.lang.ref.WeakReference;
import java.util.IdentityHashMap;
import java.util.Map;

public class ReferenceTypesDemo {
    static Object strongRoot;
    static final ReferenceQueue<Object> QUEUE = new ReferenceQueue<>();

    static class Refs {
        SoftReference<Object> soft;
        WeakReference<Object> weak;
        PhantomReference<Object> phantom;
    }

    // 在独立方法里造对象，返回后局部变量不再算强引用
    static Refs make() {
        Refs r = new Refs();
        strongRoot = new Object();
        Object softObj = new byte[1024];
        Object weakObj = new byte[1024];
        Object phantomObj = new byte[1024];
        r.soft = new SoftReference<>(softObj, QUEUE);
        r.weak = new WeakReference<>(weakObj, QUEUE);
        r.phantom = new PhantomReference<>(phantomObj, QUEUE);
        return r;
    }

    public static void main(String[] args) throws Exception {
        String label = args.length > 0 ? args[0] : "default";
        Refs r = make();
        System.out.println("[" + label + "] GC 前: soft=" + (r.soft.get() != null)
                + " weak=" + (r.weak.get() != null)
                + " phantom.get()=" + r.phantom.get());

        for (int i = 0; i < 5; i++) {
            System.gc();
            Thread.sleep(50);
        }

        Map<Object, String> names = new IdentityHashMap<>();
        names.put(r.soft, "soft");
        names.put(r.weak, "weak");
        names.put(r.phantom, "phantom");
        StringBuilder enqueued = new StringBuilder();
        for (Reference<?> ref; (ref = QUEUE.poll()) != null; ) {
            if (enqueued.length() > 0) enqueued.append(",");
            enqueued.append(names.getOrDefault(ref, "unknown"));
        }

        System.out.println("[" + label + "] GC 后: strongRoot=" + (strongRoot != null)
                + " soft=" + (r.soft.get() != null)
                + " weak=" + (r.weak.get() != null)
                + " phantom.get()=" + r.phantom.get());
        System.out.println("[" + label + "] 已入队的引用: " + (enqueued.length() == 0 ? "无" : enqueued));
    }
}
