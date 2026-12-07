import java.lang.ref.PhantomReference;
import java.lang.ref.ReferenceQueue;

/**
 * 观察路断之后的顺序：finalize 先跑，虚引用随后入队。
 * JDK 17 里 finalize 自 JDK 9 起已 deprecated，但默认仍启用。
 */
public class FinalizeDemo {
    static final ReferenceQueue<Object> QUEUE = new ReferenceQueue<>();

    static class Doomed {
        @Override
        protected void finalize() throws Throwable {
            System.out.println("finalize: Doomed.finalize() 执行，线程=" + Thread.currentThread().getName());
            super.finalize();
        }
    }

    static PhantomReference<Object> make() {
        Object obj = new Doomed();
        return new PhantomReference<>(obj, QUEUE);
    }

    public static void main(String[] args) throws Exception {
        PhantomReference<Object> phantom = make();
        System.out.println("虚引用 get() 恒定返回: " + phantom.get());
        boolean enqueued = false;
        for (int i = 0; i < 20 && !enqueued; i++) {
            System.gc();
            System.runFinalization();
            enqueued = QUEUE.remove(100) == phantom;
        }
        System.out.println("虚引用已入队: " + enqueued);
    }
}
