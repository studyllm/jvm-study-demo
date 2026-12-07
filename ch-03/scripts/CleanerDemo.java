import java.lang.ref.Cleaner;

public class CleanerDemo {
    static final Cleaner CLEANER = Cleaner.create();

    static class State implements Runnable {
        private final String name;
        State(String name) { this.name = name; }
        @Override public void run() {
            System.out.println("clean: " + name + " 的清理动作执行，线程=" + Thread.currentThread().getName());
        }
    }

    static class Resource implements AutoCloseable {
        private final State state;
        private final Cleaner.Cleanable cleanable;
        Resource(String name) {
            this.state = new State(name);
            this.cleanable = CLEANER.register(this, state);
        }
        @Override
        public void close() { cleanable.clean(); }
    }

    static void makeUnreachable() {
        Resource r = new Resource("未调 close");
    }

    public static void main(String[] args) throws Exception {
        Resource explicit = new Resource("显式 close");
        explicit.close();
        makeUnreachable();
        for (int i = 0; i < 10; i++) {
            System.gc();
            Thread.sleep(100);
        }
    }
}
