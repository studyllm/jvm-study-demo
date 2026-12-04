import java.util.ArrayList;
import java.util.List;

public class FullGcDemo {
    public static void main(String[] args) {
        List<byte[]> hold = new ArrayList<>();
        int chunk = 8 * 1024;
        // 先留住大约一块 Eden，让第一次 Young GC 因分配失败发生，
        // 并且存活对象装不进 Survivor，溢出到 Old。
        retain(hold, chunk, 15 * 1024 * 1024);
        // 再留住大约 8MB，让年轻代重新被活对象占满，然后显式触发整堆回收。
        retain(hold, chunk, 8 * 1024 * 1024);
        System.gc();
        System.out.println("done, held=" + hold.size());
    }

    private static void retain(List<byte[]> hold, int chunk, int bytes) {
        int allocated = 0;
        while (allocated < bytes) {
            hold.add(new byte[chunk]);
            allocated += chunk;
        }
    }
}
