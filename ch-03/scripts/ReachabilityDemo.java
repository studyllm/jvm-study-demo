import java.lang.ref.ReferenceQueue;
import java.lang.ref.WeakReference;

public class ReachabilityDemo {
    static class Holder {
        final Object child;
        Holder(Object child) { this.child = child; }
    }

    static Object root;                       // 存活类的静态字段建立强引用路径
    static WeakReference<Object> heldByRoot;
    static WeakReference<Object> cutOff;
    static final ReferenceQueue<Object> Q_HELD = new ReferenceQueue<>();
    static final ReferenceQueue<Object> Q_CUT = new ReferenceQueue<>();

    // 本例在方法返回后不再持有这些局部对象的强引用
    static void setup() {
        Object kept = new Object();
        root = kept;
        heldByRoot = new WeakReference<>(kept, Q_HELD);

        Holder holder = new Holder(new Object());
        cutOff = new WeakReference<>(holder.child, Q_CUT);
    }

    public static void main(String[] args) throws Exception {
        setup();
        for (int i = 0; i < 5; i++) {
            System.gc();
            Thread.sleep(50);
        }
        System.out.println("静态字段强引用着的对象: weak.get() != null = " + (heldByRoot.get() != null));
        System.out.println("强链已断、只剩弱引用的对象: weak.get() == null = " + (cutOff.get() == null));
        System.out.println("被清掉的弱引用已入队: " + (Q_CUT.poll() == cutOff));
        System.out.println("强引用还在时弱引用未入队: " + (Q_HELD.poll() == null));
    }
}
